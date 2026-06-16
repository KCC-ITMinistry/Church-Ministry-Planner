import 'package:supabase_flutter/supabase_flutter.dart';
import '../../authentication/domain/app_user.dart';
import '../domain/member.dart';
import 'members_repository.dart';

class SupabaseMembersRepository implements MembersRepository {
  final SupabaseClient _supabase;

  SupabaseMembersRepository(this._supabase);

  @override
  Stream<List<Member>> watchMembers() {
    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('is_active', true) // Server-side filter
        .order('name')
        .map((data) => data
            .map((json) {
              return Member(
                id: json['id'],
                name: json['name'],
                email: json['email'],
                role: _parseRole(json['role']),
              );
            }).toList());
  }
  
  AppRole _parseRole(String? role) {
    final normalized = role?.toLowerCase().trim();
    switch (normalized) {
      case 'itadmin':
      case 'it_admin':
        return AppRole.itAdmin;
      case 'admin':
        return AppRole.admin;
      case 'leader':
      case 'keyleader':
        return AppRole.keyLeader;
      case 'impactleader':
        return AppRole.impactLeader;
      case 'coleader':
      case 'co_leader':
        return AppRole.coLeader;
      default:
        return AppRole.volunteer;
    }
  }

  @override
  Stream<List<MinistryTeam>> watchAllTeams() {
    return _supabase
        .from('ministry_teams')
        .stream(primaryKey: ['id'])
        .eq('is_active', true) // Server-side filter
        .order('name')
        .map((data) => data
            .map((json) {
              final rolesList = json['roles'] as List<dynamic>?;
              return MinistryTeam(
                id: json['id'],
                name: json['name'],
                roles: rolesList != null ? List<String>.from(rolesList) : ['Member'],
              );
            }).toList());
  }

  @override
  Stream<List<MemberTeamAssignment>> watchMemberTeams(String userId) {
    return _supabase
        .from('team_members')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .asyncMap((data) async {
          // Local filter for soft delete (cannot chain .eq in stream)
          print('DEBUG: watchMemberTeams raw data count: ${data.length}');
          final activeAssignments = data.where((json) => json['is_active'] != false).toList();
          print('DEBUG: watchMemberTeams active count: ${activeAssignments.length}');
          
          if (activeAssignments.isEmpty) return <MemberTeamAssignment>[];
          
          final assignments = <MemberTeamAssignment>[];
          
          // Get all team IDs to fetch names
          final teamIds = activeAssignments.map((e) => e['team_id'] as Object).toList();
           
          final teamsData = await _supabase
              .from('ministry_teams')
              .select('id, name')
              .filter('id', 'in', teamIds)
              .eq('is_active', true); // Only active teams
              
          final teamNameMap = {
            for (var t in teamsData) t['id']: t['name']
          };

          for (var item in activeAssignments) {
            final tId = item['team_id'];
            if (teamNameMap.containsKey(tId)) {
               assignments.add(MemberTeamAssignment(
                 teamId: tId,
                 teamName: teamNameMap[tId],
                 role: item['role'] ?? 'Member',
               ));
            }
          }
          return assignments;
        });
  }

  @override
  Future<void> updateTeamMemberRole(String userId, String teamId, String newRole) async {
    await _supabase
        .from('team_members')
        .update({'role': newRole})
        .match({'user_id': userId, 'team_id': teamId});
  }

  @override
  Future<void> updateMemberRole(String userId, String role) async {
     // Normalize to lowercase to match DB constraint (e.g. itAdmin -> itadmin)
     await _supabase.from('profiles').update({'role': role.toLowerCase()}).eq('id', userId);
  }

  @override
  Future<void> updateMemberEmail(String userId, String newEmail) async {
     await _supabase.from('profiles').update({'email': newEmail}).eq('id', userId);
  }

  @override
  Future<void> addToTeam(String userId, String teamId, String roleInTeam) async {
    await _supabase.from('team_members').upsert({
      'user_id': userId,
      'team_id': teamId,
      'role': roleInTeam,
      'is_active': true, // Reactivate if it was soft deleted
    }, onConflict: 'user_id,team_id');
  }

  @override
  Future<void> removeFromTeam(String userId, String teamId) async {
    await _supabase.from('team_members').update({'is_active': false}).match({
      'user_id': userId,
      'team_id': teamId,
    });
  }

  @override
  Future<void> forcePasswordChange(String userId) async {
    await _supabase.from('profiles').update({'must_change_password': true}).eq('id', userId);
  }
}
