import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../scheduling/domain/schedule_assignment.dart';
import 'supabase_scheduling_repository.dart';
import '../../../utils/supabase_provider.dart';

abstract class SchedulingRepository {
  Future<List<ScheduleAssignment>> getAssignments(String serviceId);
  Future<void> createAssignment(ScheduleAssignment assignment);
  Future<void> deleteAssignment(String id);
  Future<void> updateAssignment(ScheduleAssignment assignment);
  Future<void> respondToAssignment(String id, AssignmentStatus status);
  Stream<List<ScheduleAssignment>> watchAssignments(String serviceId);
  Stream<List<ScheduleAssignment>> watchUserAssignments(String userId);
}

class MockSchedulingRepository implements SchedulingRepository {
  final List<ScheduleAssignment> _assignments = [];

  @override
  Future<List<ScheduleAssignment>> getAssignments(String serviceId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _assignments.where((a) => a.serviceId == serviceId).toList();
  }

  @override
  Future<void> createAssignment(ScheduleAssignment assignment) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _assignments.add(assignment);
  }

  @override
  Future<void> deleteAssignment(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _assignments.removeWhere((a) => a.id == id);
  }

  @override
  Future<void> updateAssignment(ScheduleAssignment assignment) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _assignments.indexWhere((a) => a.id == assignment.id);
    if (index != -1) {
      _assignments[index] = assignment;
    }
  }

  @override
  Future<void> respondToAssignment(String id, AssignmentStatus status) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _assignments.indexWhere((a) => a.id == id);
    if (index != -1) {
      _assignments[index] = _assignments[index].copyWith(status: status);
    }
  }

  @override
  Stream<List<ScheduleAssignment>> watchAssignments(String serviceId) async* {
    yield _assignments.where((a) => a.serviceId == serviceId).toList();
    // In real app, this would be reactive
    // In real app, this would be reactive
  }

  @override
  Stream<List<ScheduleAssignment>> watchUserAssignments(String userId) async* {
    // Lazy seed for testing: if user has no assignments, give them one pending request
    if (!_assignments.any((a) => a.memberId == userId)) {
      _assignments.add(ScheduleAssignment(
        id: 'test-assignment-${DateTime.now().millisecondsSinceEpoch}',
        serviceId: 'service-123',
        teamId: 'team-welcoming',
        memberId: userId,
        memberName: 'Volunteer',
        role: 'Greeter',
        status: AssignmentStatus.pending,
      ));
    }
    yield _assignments.where((a) => a.memberId == userId).toList();
  }
}



final schedulingRepositoryProvider = Provider<SchedulingRepository>((ref) {
  return SupabaseSchedulingRepository(ref.watch(supabaseClientProvider), ref);
});

final serviceAssignmentsProvider = StreamProvider.family<List<ScheduleAssignment>, String>((ref, serviceId) {
  final repository = ref.watch(schedulingRepositoryProvider);
  return repository.watchAssignments(serviceId).distinct((a, b) => const ListEquality().equals(a, b));
});

final userAssignmentsProvider = StreamProvider.family<List<ScheduleAssignment>, String>((ref, userId) {
  final repository = ref.watch(schedulingRepositoryProvider);
  return repository.watchUserAssignments(userId).distinct((a, b) => const ListEquality().equals(a, b));
});
