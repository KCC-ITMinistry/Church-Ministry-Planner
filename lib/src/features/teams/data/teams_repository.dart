import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../teams/domain/ministry_team.dart';
import 'supabase_teams_repository.dart';
import '../../../utils/supabase_provider.dart';
import '../../authentication/data/auth_repository.dart'; // Moved to top

abstract class TeamsRepository {
  Future<List<MinistryTeam>> getTeams();
  Future<void> addTeam(MinistryTeam team);
  Future<void> updateTeam(MinistryTeam team);
  Future<void> addMember(String teamId, TeamMember member);
  Future<void> updateMember(String teamId, TeamMember member);
  Future<void> removeMember(String teamId, String memberId);
  Future<void> deleteTeam(String teamId);
  Stream<List<MinistryTeam>> watchTeams();
  Future<List<TeamMember>> getAllUsers();
}

class MockTeamsRepository implements TeamsRepository {
  final List<MinistryTeam> _teams = [
    const MinistryTeam(
      id: '1',
      name: 'Worship Team',
      description: 'Musicians and vocalists leading worship',
      members: [
        TeamMember(id: '101', name: 'Sarah Smith', role: 'Worship Leader'),
        TeamMember(id: '102', name: 'Mike Jones', role: 'Guitarist'),
      ],
    ),
    const MinistryTeam(
      id: '2',
      name: 'Host Team',
      description: 'Welcoming guests and managing seating',
      members: [
        TeamMember(id: '201', name: 'Emily White', role: 'Greeter'),
      ],
    ),
    const MinistryTeam(
      id: '3',
      name: 'Media Team',
      description: 'Audio, Visual, and Lighting',
      members: [],
    ),
  ];

  @override
  Future<List<MinistryTeam>> getTeams() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _teams;
  }

  @override
  Future<void> addTeam(MinistryTeam team) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _teams.add(team);
  }

  @override
  Future<void> updateTeam(MinistryTeam team) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _teams.indexWhere((t) => t.id == team.id);
    if (index != -1) {
      _teams[index] = team;
    }
  }

  @override
  Future<void> addMember(String teamId, TeamMember member) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _teams.indexWhere((t) => t.id == teamId);
    if (index != -1) {
      final team = _teams[index];
      final updatedMembers = List<TeamMember>.from(team.members)..add(member);
      _teams[index] = team.copyWith(members: updatedMembers);
    }
  }

  @override
  Future<void> updateMember(String teamId, TeamMember member) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _teams.indexWhere((t) => t.id == teamId);
    if (index != -1) {
      final team = _teams[index];
      final memberIndex = team.members.indexWhere((m) => m.id == member.id);
      if (memberIndex != -1) {
        final updatedMembers = List<TeamMember>.from(team.members);
        updatedMembers[memberIndex] = member;
        _teams[index] = team.copyWith(members: updatedMembers);
      }
    }
  }

  @override
  Future<void> removeMember(String teamId, String memberId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _teams.indexWhere((t) => t.id == teamId);
    if (index != -1) {
      final team = _teams[index];
      // Create new list to ensure immutability
      final updatedMembers = team.members.where((m) => m.id != memberId).toList();
      _teams[index] = team.copyWith(members: updatedMembers);
    }
  }

  @override
  Future<void> deleteTeam(String teamId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _teams.removeWhere((t) => t.id == teamId);
  }

  @override
  Stream<List<MinistryTeam>> watchTeams() async* {
    yield _teams;
  }

  @override
  Future<List<TeamMember>> getAllUsers() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      const TeamMember(id: 'u1', name: 'Alice Volunteer', role: 'Member'),
      const TeamMember(id: 'u2', name: 'Bob Volunteer', role: 'Member'),
    ];
  }
}



final teamsRepositoryProvider = Provider<TeamsRepository>((ref) {
  return SupabaseTeamsRepository(ref.watch(supabaseClientProvider), ref);
});

final teamsListProvider = FutureProvider<List<MinistryTeam>>((ref) async {
  ref.watch(authStateChangesProvider); // Use the provider to rebuild when auth changes
  final repository = ref.watch(teamsRepositoryProvider);
  return repository.getTeams();
});

final availableUsersProvider = FutureProvider<List<TeamMember>>((ref) async {
  final repository = ref.watch(teamsRepositoryProvider);
  return repository.getAllUsers();
});
