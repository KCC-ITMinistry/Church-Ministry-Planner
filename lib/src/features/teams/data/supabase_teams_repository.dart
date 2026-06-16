import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../teams/domain/ministry_team.dart';
import 'teams_repository.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart'; // Added AppRole import

class SupabaseTeamsRepository implements TeamsRepository {
  final SupabaseClient _supabase;
  final Ref _ref;

  SupabaseTeamsRepository(this._supabase, this._ref);

  @override
  Future<List<MinistryTeam>> getTeams() async {
    final user = _ref.read(authRepositoryProvider).currentUser;
    print('DEBUG: getTeams - User: ${user?.uid}, Role: ${user?.role}');
    
    if (user == null) return [];

    final isAdmin = user.role == AppRole.admin || user.role == AppRole.itAdmin || user.role == AppRole.impactLeader;

    // Base query
    var query = _supabase
        .from('ministry_teams')
        .select('*, team_members!inner(*, profiles!team_members_user_id_fkey(name, role))') 
        .eq('is_active', true);

    if (isAdmin) {
       // Admin query: Select all
       query = _supabase
        .from('ministry_teams')
        .select('*, team_members(*, profiles!team_members_user_id_fkey(name, role))')
        .eq('is_active', true);
    } else {
      // If not admin, only fetch teams where the user is a member.
      // 1. Fetch My Team IDs first.
      final myTeamIdsResponse = await _supabase
          .from('team_members')
          .select('team_id')
          .eq('user_id', user.uid)
          .eq('is_active', true);
          
      final myTeamIds = (myTeamIdsResponse as List<dynamic>).map((e) => e['team_id'] as String).toList();
      
      print('DEBUG: getTeams - My Teams: $myTeamIds');

      if (myTeamIds.isEmpty) return [];
      
      query = _supabase
        .from('ministry_teams')
        .select('*, team_members(*, profiles!team_members_user_id_fkey(name, role))') // Standard join to get all members
        .eq('is_active', true)
        .filter('id', 'in', myTeamIds);
    }

    final response = await query;
    final data = response as List<dynamic>;
    
    return data.map((json) {
       final membersList = json['team_members'] as List<dynamic>? ?? [];
       final activeMembers = membersList.where((m) => m['is_active'] != false).toList();
       
       json['team_members'] = activeMembers;
       return _mapTeam(json);
    }).toList();
  }

  MinistryTeam _mapTeam(Map<String, dynamic> json) {
    final membersJson = json['team_members'] as List<dynamic>? ?? [];
    final members = membersJson.map((m) {
      final profile = m['profiles'] as Map<String, dynamic>?;
      return TeamMember(
        id: m['user_id'], // Using user_id as member ID
        name: profile?['name'] ?? 'Unknown',
        role: m['role'],
        appRole: profile?['role'], // Map App Role
        addedBy: m['added_by'],
      );
    }).toList();

    return MinistryTeam(
      id: json['id'],
      name: json['name'],
      description: json['description'] ?? '',
      members: members,
      roles: List<String>.from(json['roles'] ?? []),
      addedBy: json['added_by'],
    );
  }

  @override
  Future<void> addTeam(MinistryTeam team) async {
    await _supabase.from('ministry_teams').insert({
      'name': team.name,
      'description': team.description,
      'roles': team.roles,
      'added_by': _ref.read(authRepositoryProvider).currentUser?.uid,
    });
  }

  @override
  Future<void> updateTeam(MinistryTeam team) async {
    await _supabase.from('ministry_teams').update({
      'name': team.name,
      'description': team.description,
      'roles': team.roles,
    }).eq('id', team.id);
  }

  @override
  Future<void> deleteTeam(String teamId) async {
    // Soft delete team
    await _supabase.from('ministry_teams').update({'is_active': false}).eq('id', teamId);
  }

  @override
  Future<void> addMember(String teamId, TeamMember member) async {
     // Member here implies adding a user to a team. The UI might pass just ID.
     // For now we assume member.id is valid user_id.
     final user = _ref.read(authRepositoryProvider).currentUser;
     print('DEBUG: addMember - User ID: ${user?.uid}');

     await _supabase.from('team_members').upsert({
       'team_id': teamId,
       'user_id': member.id,
       'role': member.role,
       'added_by': user?.uid,
       'is_active': true, // Reactivate if soft deleted
     }, onConflict: 'team_id, user_id');
  }

  @override
  Future<void> updateMember(String teamId, TeamMember member) async {
     await _supabase.from('team_members').update({
       'role': member.role,
     }).match({
       'team_id': teamId,
       'user_id': member.id,
     });
  }

  @override
  Future<void> removeMember(String teamId, String memberId) async {
     // Soft delete member
     await _supabase.from('team_members').update({'is_active': false}).match({
       'team_id': teamId,
       'user_id': memberId,
     });
  }

  @override
  Stream<List<MinistryTeam>> watchTeams() {
     final user = _ref.read(authRepositoryProvider).currentUser;
     print('DEBUG: watchTeams - User: ${user?.uid}, Role: ${user?.role}');

     if (user == null) return Stream.value([]);

     final isAdmin = user.role == AppRole.admin || user.role == AppRole.itAdmin || user.role == AppRole.impactLeader;
     
    return _supabase
        .from('ministry_teams')
        .stream(primaryKey: ['id'])
        .eq('is_active', true) 
        .asyncMap((teams) async {
          // Local filter for soft deleted teams in stream update
          var activeTeams = teams.where((t) => t['is_active'] != false).toList();
          
          if (!isAdmin) {
              final myTeamIdsResponse = await _supabase
                  .from('team_members')
                  .select('team_id')
                  .eq('user_id', user.uid)
                  .eq('is_active', true);
              final myTeamIds = (myTeamIdsResponse as List<dynamic>).map((e) => e['team_id'] as String).toSet();
              
              activeTeams = activeTeams.where((t) => myTeamIds.contains(t['id'])).toList();
          }

          if (activeTeams.isEmpty) return <MinistryTeam>[];

          final teamIds = activeTeams.map((t) => t['id'] as String).toList();
      
          final membersResponse = await _supabase
              .from('team_members')
              .select('*, profiles!team_members_user_id_fkey(name, role)') // Fetch role
              .filter('team_id', 'in', teamIds)
              .eq('is_active', true); // Fetch only active members
          
          final membersData = membersResponse as List<dynamic>;
      
          // Group members by team_id
          final membersByTeam = <String, List<TeamMember>>{};
          for (var m in membersData) {
            final tid = m['team_id'] as String;
            final profile = m['profiles'] as Map<String, dynamic>?;
            final member = TeamMember(
              id: m['user_id'],
              name: profile?['name'] ?? 'Unknown',
              role: m['role'],
              appRole: profile?['role'], // Map App Role
              addedBy: m['added_by'],
            );
            membersByTeam.putIfAbsent(tid, () => []).add(member);
          }

          return activeTeams.map((json) {
             return MinistryTeam(
                id: json['id'],
                name: json['name'],
                description: json['description'] ?? '',
                members: membersByTeam[json['id']] ?? [],
                roles: List<String>.from(json['roles'] ?? []),
                addedBy: json['added_by'],
             );
          }).toList();
    });
  }

  @override
  Future<List<TeamMember>> getAllUsers() async {
    final response = await _supabase.from('profiles')
        .select('id, name, role') 
        .eq('is_active', true); // Only active profiles
        
    final data = response as List<dynamic>;
    return data
        .where((json) {
           final role = (json['role'] as String?)?.toLowerCase() ?? '';
           // Filter out IT Admins
           return role != 'it_admin' && role != 'itadmin';
        })
        .map((json) {
          return TeamMember(
            id: json['id'],
            name: json['name'] ?? 'Unknown',
            role: 'Member', 
            appRole: json['role'], // Map App Role
          );
    }).toList();
  }
}
