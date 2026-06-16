import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../error_handling/data/error_logging_service.dart';
import '../../error_handling/domain/app_exception.dart';
import '../../scheduling/domain/schedule_assignment.dart';
import '../../../utils/date_time_extensions.dart'; // Added
import 'scheduling_repository.dart';
import '../../authentication/data/auth_repository.dart';

class SupabaseSchedulingRepository implements SchedulingRepository {
  final SupabaseClient _supabase;
  final Ref _ref;

  SupabaseSchedulingRepository(this._supabase, this._ref);

  @override
  Future<List<ScheduleAssignment>> getAssignments(String serviceId) async {
    try {
      final response = await _supabase
          .from('schedule_assignments')
          .select('*, profiles!schedule_assignments_member_id_fkey(name), ministry_teams!schedule_assignments_team_id_fkey(name)') // Join profiles AND teams
          .eq('service_id', serviceId)
          .eq('is_active', true); // Filter active only

      final data = response as List<dynamic>;
      return data.map((json) => _mapAssignment(json)).toList();
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'getAssignments');
      throw ErrorHandler.from(e);
    }
  }

  ScheduleAssignment _mapAssignment(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    final team = json['ministry_teams'] as Map<String, dynamic>?; // Get team
    
    return ScheduleAssignment(
      id: json['id'],
      serviceId: json['service_id'],
      teamId: json['team_id'],
      teamName: team?['name'] ?? 'Unknown Team', // Map teamName
      memberId: json['member_id'],
      memberName: profile?['name'] ?? 'Unknown',
      role: json['role'],
      status: _parseStatus(json['status']),
      checkInTime: json['check_in_time'] != null ? DateTime.tryParse(json['check_in_time'])?.toIst() : null,
      addedBy: json['added_by'],
    );
  }

  AssignmentStatus _parseStatus(String status) {
    return AssignmentStatus.values.firstWhere(
      (e) => e.name == status,
      orElse: () => AssignmentStatus.pending,
    );
  }

  @override
  Future<void> createAssignment(ScheduleAssignment assignment) async {
    try {
      await _supabase.from('schedule_assignments').insert({
        'service_id': assignment.serviceId,
        'team_id': assignment.teamId,
        'member_id': assignment.memberId,
        'role': assignment.role,
        'status': assignment.status.name,
        'added_by': _ref.read(authRepositoryProvider).currentUser?.uid,
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw AppException('Member already assigned', 'This member is already assigned to this team for this service.');
      }
      _ref.read(errorLoggingServiceProvider).logError(e, StackTrace.current, context: 'createAssignment');
      throw ErrorHandler.from(e);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'createAssignment');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Future<void> respondToAssignment(String id, AssignmentStatus status) async {
    try {
      await _supabase.from('schedule_assignments').update({
        'status': status.name,
        // Optional: 'responded_at': DateTime.now().toUtc().toIso8601String(), if column exists
      }).eq('id', id);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'respondToAssignment');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Future<void> updateAssignment(ScheduleAssignment assignment) async {
    try {
      await _supabase.from('schedule_assignments').update({
        'role': assignment.role,
        'status': assignment.status.name,
      }).eq('id', assignment.id);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'updateAssignment');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Future<void> deleteAssignment(String id) async {
    try {
      await _supabase.from('schedule_assignments').update({'is_active': false}).eq('id', id);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'deleteAssignment');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Stream<List<ScheduleAssignment>> watchAssignments(String serviceId) {
    return _supabase
        .from('schedule_assignments')
        .stream(primaryKey: ['id'])
        .eq('service_id', serviceId)
        .asyncMap<List<ScheduleAssignment>>((data) async {
          try {
            // Local filter for soft delete (cannot chain multiple .eq in stream)
            final activeData = data.where((json) => json['is_active'] != false).toList();
            
            if (activeData.isEmpty) return [];

            final memberIds = activeData.map((e) => e['member_id']).toSet().toList();
            final teamIds = activeData.map((e) => e['team_id']).toSet().toList();
            
            // Fetch related data
            final profilesFuture = _supabase.from('profiles').select('id, name').filter('id', 'in', memberIds);
            final teamsFuture = _supabase.from('ministry_teams').select('id, name').filter('id', 'in', teamIds);
            
            final results = await Future.wait([profilesFuture, teamsFuture]);
            final profiles = results[0] as List<dynamic>;
            final teams = results[1] as List<dynamic>;
            
            final profileMap = {
              for (var p in profiles) p['id']: p['name']
            };
            final teamMap = {
               for (var t in teams) t['id']: t['name']
            };

            return activeData.map((json) {
              final name = profileMap[json['member_id']] ?? 'Unknown';
              final tName = teamMap[json['team_id']] ?? 'Unknown Team';
              
              return ScheduleAssignment(
                id: json['id'],
                serviceId: json['service_id'],
                teamId: json['team_id'],
                teamName: tName, // Map teamName
                memberId: json['member_id'],
                memberName: name, 
                role: json['role'],
                status: _parseStatus(json['status']),
                checkInTime: json['check_in_time'] != null ? DateTime.tryParse(json['check_in_time'])?.toIst() : null, // UTC -> IST
                addedBy: json['added_by'],
              );
            }).toList();
          } catch (e, stack) {
             _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchAssignments_map');
             throw ErrorHandler.from(e);
          }
        })
        .handleError((e, stack) {
           _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchAssignments_stream');
           throw ErrorHandler.from(e);
        });
  }

  @override
  Stream<List<ScheduleAssignment>> watchUserAssignments(String userId) {
     return _supabase
        .from('schedule_assignments')
        .stream(primaryKey: ['id'])
        .eq('member_id', userId)
        .asyncMap<List<ScheduleAssignment>>((data) async {
          try {
             // Local filter
             final activeData = data.where((json) => json['is_active'] != false).toList();
             
             if (activeData.isEmpty) return [];
             
             // Fetch service details for these assignments
             final serviceIds = activeData.map((e) => e['service_id']).toSet().toList();
             
             final now = DateTime.now();
             final startOfDay = DateTime(now.year, now.month, now.day).toUtc().toIso8601String();

             final services = await _supabase.from('service_events')
                 .select()
                 .filter('id', 'in', serviceIds)
                 .gte('service_date', startOfDay)
                 .eq('is_active', true); // Ensure we only get active services
             
             final serviceMap = {
               for (var s in services) s['id']: s
             };

             return activeData.map((json) {
              final serviceData = serviceMap[json['service_id']];
              if (serviceData == null) return null; // Skip if service is in the past (filtered out)

              // Convert service date to IST
              final DateTime? sDate = serviceData != null ? DateTime.parse(serviceData['service_date']).toIst() : null;
              
              return ScheduleAssignment(
                id: json['id'],
                serviceId: json['service_id'],
                teamId: json['team_id'],
                memberId: json['member_id'],
                memberName: 'Me', 
                role: json['role'],
                status: _parseStatus(json['status']),
                serviceTitle: serviceData?['title'] ?? 'Unknown Service',
                serviceDateTime: sDate,
                serviceDescription: serviceData?['description'],
                checkInTime: json['check_in_time'] != null ? DateTime.tryParse(json['check_in_time'])?.toIst() : null, // UTC -> IST
                addedBy: json['added_by'],
              );
            }).whereType<ScheduleAssignment>().toList();
          } catch (e, stack) {
             _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchUserAssignments_map');
             throw ErrorHandler.from(e);
          }
        })
        .handleError((e, stack) {
           _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchUserAssignments_stream');
           throw ErrorHandler.from(e);
        });
  }
}
