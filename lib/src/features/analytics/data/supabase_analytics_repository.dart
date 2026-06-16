import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../analytics/domain/analytics_stats.dart';
import 'analytics_repository.dart';

class SupabaseAnalyticsRepository implements AnalyticsRepository {
  final SupabaseClient _supabase;

  SupabaseAnalyticsRepository(this._supabase);

  @override
  Future<AnalyticsStats> getGlobalStats() async {
    // 1. Fetch assignments
    final response = await _supabase
        .from('schedule_assignments')
        .select('*, profiles(name)') // Join profiles directly here is supported in Future
        .eq('is_active', true) // Filter active only
        .not('check_in_time', 'is', null);

    final data = response as List<dynamic>;

    // 2. Aggregate Data
    final uniqueServiceIds = <String>{};
    final uniqueVolunteerIds = <String>{};
    final volunteerServiceCounts = <String, int>{};
    final volunteerNames = <String, String>{};
    final monthlyCounts = <String, int>{};

    for (final row in data) {
      final serviceId = row['service_id'] as String;
      final memberId = row['member_id'] as String;
      final checkInTimeStr = row['check_in_time'] as String;
      final profile = row['profiles'] as Map<String, dynamic>?;
      
      uniqueServiceIds.add(serviceId);
      uniqueVolunteerIds.add(memberId);

      volunteerServiceCounts[memberId] = (volunteerServiceCounts[memberId] ?? 0) + 1;
      if (profile != null && profile['name'] != null) {
        volunteerNames[memberId] = profile['name'];
      }

      final checkInDate = DateTime.parse(checkInTimeStr).toLocal();
      final monthKey = _getMonthAbbr(checkInDate.month);
      monthlyCounts[monthKey] = (monthlyCounts[monthKey] ?? 0) + 1;
    }

    // 3. Construct Top Servers List
    final sortedVolunteers = volunteerServiceCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topServers = sortedVolunteers.take(10).map((entry) {
      return VolunteerStats(
        volunteerId: entry.key,
        volunteerName: volunteerNames[entry.key] ?? 'Unknown',
        serviceCount: entry.value,
      );
    }).toList();

    return AnalyticsStats(
      totalServices: uniqueServiceIds.length,
      totalVolunteers: uniqueVolunteerIds.length,
      topServers: topServers,
      servicesPerMonth: monthlyCounts,
    );
  }

  @override
  Stream<AnalyticsStats> watchGlobalStats() {
    return _supabase
        .from('schedule_assignments')
        .stream(primaryKey: ['id'])
        .asyncMap((data) async {
          // 1. Filter assignments that have check_in_time AND are active
          final checkedInAssignments = data.where((json) => json['check_in_time'] != null && json['is_active'] != false).toList();

          // 2. Aggregate Data
          final uniqueServiceIds = <String>{};
          final uniqueVolunteerIds = <String>{};
          final volunteerServiceCounts = <String, int>{};
          final monthlyCounts = <String, int>{};

          for (final row in checkedInAssignments) {
            final serviceId = row['service_id'] as String;
            final memberId = row['member_id'] as String;
            final checkInTimeStr = row['check_in_time'] as String;
            
            uniqueServiceIds.add(serviceId);
            uniqueVolunteerIds.add(memberId);

            volunteerServiceCounts[memberId] = (volunteerServiceCounts[memberId] ?? 0) + 1;

            final checkInDate = DateTime.parse(checkInTimeStr).toLocal();
            final monthKey = _getMonthAbbr(checkInDate.month);
            monthlyCounts[monthKey] = (monthlyCounts[monthKey] ?? 0) + 1;
          }

          // 3. Fetch Profile Names for Top Servers
          final uniqueMemberIds = volunteerServiceCounts.keys.toList();
          final volunteerNames = <String, String>{};
          
          if (uniqueMemberIds.isNotEmpty) {
            final profiles = await _supabase
                .from('profiles')
                .select('id, name')
                .filter('id', 'in', uniqueMemberIds);
            
            for (final p in profiles) {
              volunteerNames[p['id']] = p['name'];
            }
          }

          // 4. Construct Top Servers List
          final sortedVolunteers = volunteerServiceCounts.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          final topServers = sortedVolunteers.take(10).map((entry) {
            return VolunteerStats(
              volunteerId: entry.key,
              volunteerName: volunteerNames[entry.key] ?? 'Unknown',
              serviceCount: entry.value,
            );
          }).toList();

          return AnalyticsStats(
            totalServices: uniqueServiceIds.length,
            totalVolunteers: uniqueVolunteerIds.length,
            topServers: topServers,
            servicesPerMonth: monthlyCounts,
          );
        });
  }

  String _getMonthAbbr(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    if (month >= 1 && month <= 12) return months[month - 1];
    return 'unk';
  }
}
