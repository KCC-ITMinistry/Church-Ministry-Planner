import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/data/auth_repository.dart';
import '../../services/data/services_repository.dart';
import '../../scheduling/data/scheduling_repository.dart';
import '../../teams/data/teams_repository.dart';
import '../domain/analytics_stats.dart';
import '../../../utils/supabase_provider.dart'; // Fixed import path
import 'supabase_analytics_repository.dart'; // Added

abstract class AnalyticsRepository {
  Future<AnalyticsStats> getGlobalStats();
  Stream<AnalyticsStats> watchGlobalStats(); // Added
}

class MockAnalyticsRepository implements AnalyticsRepository {
  // In a real app, this would query a backend or aggregate local data from other repositories.
  // For this mock, we'll generate static data or pull from existing mock repos if possible.
  // To keep it simple and robust for the demo, we'll generate realistic mock data.

  @override
  Future<AnalyticsStats> getGlobalStats() async {
    await Future.delayed(const Duration(seconds: 1)); // Simulate calculation

    return AnalyticsStats(
      totalServices: 24,
      totalVolunteers: 45,
      topServers: [
        VolunteerStats(volunteerId: 'v1', volunteerName: 'Sarah Smith', serviceCount: 18),
        VolunteerStats(volunteerId: 'v2', volunteerName: 'John Doe', serviceCount: 15),
        VolunteerStats(volunteerId: 'v3', volunteerName: 'Emily Davis', serviceCount: 12),
        VolunteerStats(volunteerId: 'v4', volunteerName: 'Michael Brown', serviceCount: 10),
        VolunteerStats(volunteerId: 'v5', volunteerName: 'David Wilson', serviceCount: 8),
      ],
      servicesPerMonth: {
        'Jan': 4,
        'Feb': 4,
        'Mar': 5,
        'Apr': 4,
        'May': 4,
        'Jun': 5,
      },
    );
  }
  @override
  Stream<AnalyticsStats> watchGlobalStats() async* {
    yield await getGlobalStats();
  }
}

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  // Use Supabase implementation
  return SupabaseAnalyticsRepository(ref.watch(supabaseClientProvider));
});

final analyticsStatsProvider = StreamProvider<AnalyticsStats>((ref) {
  final repository = ref.watch(analyticsRepositoryProvider);
  return repository.watchGlobalStats();
});
