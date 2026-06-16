import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../attendance/domain/attendance_record.dart';
import '../../../utils/supabase_provider.dart'; // Fixed import path
import 'supabase_attendance_repository.dart'; // Added

abstract class AttendanceRepository {
  Future<List<AttendanceRecord>> getAttendance(String serviceId);
  Future<void> checkIn(AttendanceRecord record);
  Future<void> checkOut(String serviceId, String memberId);
  Future<void> removeCheckIn(String serviceId, String memberId);
  Stream<List<AttendanceRecord>> watchAttendance(String serviceId);
}

class MockAttendanceRepository implements AttendanceRepository {
  final List<AttendanceRecord> _records = [];

  @override
  Future<List<AttendanceRecord>> getAttendance(String serviceId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _records.where((r) => r.serviceId == serviceId).toList();
  }

  @override
  Future<void> checkIn(AttendanceRecord record) async {
    await Future.delayed(const Duration(milliseconds: 500));
    // Avoid duplicate check-ins
    final existingIndex = _records.indexWhere((r) => r.serviceId == record.serviceId && r.memberId == record.memberId);
    if (existingIndex == -1) {
      _records.add(record);
    } else {
      _records[existingIndex] = record;
    }
  }

  @override
  Future<void> checkOut(String serviceId, String memberId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _records.indexWhere((r) => r.serviceId == serviceId && r.memberId == memberId);
    if (index != -1) {
      final old = _records[index];
      _records[index] = AttendanceRecord(
        id: old.id,
        serviceId: old.serviceId,
        memberId: old.memberId,
        checkInTime: old.checkInTime,
        checkOutTime: DateTime.now(),
        isAutoCheckout: old.isAutoCheckout,
      );
    }
  }

  @override
  Future<void> removeCheckIn(String serviceId, String memberId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _records.removeWhere((r) => r.serviceId == serviceId && r.memberId == memberId);
  }

  @override
  Stream<List<AttendanceRecord>> watchAttendance(String serviceId) async* {
    yield _records.where((r) => r.serviceId == serviceId).toList();
    // In real app, this would be reactive
  }
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  // Use Supabase implementation
  return SupabaseAttendanceRepository(ref.watch(supabaseClientProvider));
});

final attendanceProvider = FutureProvider.family<List<AttendanceRecord>, String>((ref, serviceId) async {
  final repository = ref.watch(attendanceRepositoryProvider);
  return repository.getAttendance(serviceId);
});
