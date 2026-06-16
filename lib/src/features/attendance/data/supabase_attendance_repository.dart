import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../attendance/domain/attendance_record.dart';
import 'attendance_repository.dart';

class SupabaseAttendanceRepository implements AttendanceRepository {
  final SupabaseClient _supabase;

  SupabaseAttendanceRepository(this._supabase);

  @override
  Future<List<AttendanceRecord>> getAttendance(String serviceId) async {
    // We query schedule_assignments where check_in_time is NOT NULL
    final response = await _supabase
        .from('schedule_assignments')
        .select()
        .eq('service_id', serviceId)
        .eq('is_active', true) // Only active assignments
        .not('check_in_time', 'is', null);

    final data = response as List<dynamic>;
    return data.map((json) {
       return AttendanceRecord(
         id: json['id'],
         serviceId: json['service_id'],
         memberId: json['member_id'],
         checkInTime: DateTime.parse(json['check_in_time']).toLocal(),
         checkOutTime: json['check_out_time'] != null ? DateTime.parse(json['check_out_time']).toLocal() : null,
         isAutoCheckout: json['is_auto_checkout'] ?? false,
       );
    }).toList();
  }

  @override
  Future<void> checkIn(AttendanceRecord record) async {
    // Logic: Checking in means updating the existing assignment's check_in_time
    // We assume an assignment exists for this member/service combination.
    // If not, we might need to handle it, but for now we trust the UI flow.
    
    // Convert local time to UTC ISO string for DB
    final checkInIso = record.checkInTime.toUtc().toIso8601String();

    await _supabase
        .from('schedule_assignments')
        .update({'check_in_time': checkInIso, 'check_out_time': null, 'is_auto_checkout': false})
        .eq('service_id', record.serviceId)
        .eq('member_id', record.memberId);
  }

  @override
  Future<void> checkOut(String serviceId, String memberId) async {
    final checkOutIso = DateTime.now().toUtc().toIso8601String();

    await _supabase
        .from('schedule_assignments')
        .update({'check_out_time': checkOutIso, 'is_auto_checkout': false})
        .eq('service_id', serviceId)
        .eq('member_id', memberId);
  }

  @override
  Future<void> removeCheckIn(String serviceId, String memberId) async {
    await _supabase
        .from('schedule_assignments')
        .update({
          'check_in_time': null,
          'check_out_time': null,
          'is_auto_checkout': false
        })
        .eq('service_id', serviceId)
        .eq('member_id', memberId);
  }

  @override
  Stream<List<AttendanceRecord>> watchAttendance(String serviceId) {
    return _supabase
        .from('schedule_assignments')
        .stream(primaryKey: ['id'])
        .eq('service_id', serviceId)
        .map((data) {
          // Filter for checked-in AND active
          final checkedIn = data.where((json) => json['check_in_time'] != null && json['is_active'] != false).toList();
          
          return checkedIn.map((json) {
             return AttendanceRecord(
               id: json['id'],
               serviceId: json['service_id'],
               memberId: json['member_id'],
               checkInTime: DateTime.parse(json['check_in_time']).toLocal(),
               checkOutTime: json['check_out_time'] != null ? DateTime.parse(json['check_out_time']).toLocal() : null,
               isAutoCheckout: json['is_auto_checkout'] ?? false,
             );
          }).toList();
        });
  }
}
