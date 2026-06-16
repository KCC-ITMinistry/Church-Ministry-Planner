import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/domain/app_user.dart';
import '../domain/member.dart';
import 'supabase_members_repository.dart';
import '../../../utils/supabase_provider.dart';

// Ministry Team Model (simple version for this feature)
class MinistryTeam {
  final String id;
  final String name;
  final List<String> roles;

  const MinistryTeam({
    required this.id, 
    required this.name, 
    this.roles = const [],
  });
}

class MemberTeamAssignment {
  final String teamId;
  final String teamName;
  final String role;

  const MemberTeamAssignment({
    required this.teamId,
    required this.teamName,
    required this.role,
  });
}

abstract class MembersRepository {
  Stream<List<Member>> watchMembers();
  Stream<List<MinistryTeam>> watchAllTeams();
  Stream<List<MemberTeamAssignment>> watchMemberTeams(String userId);

  Future<void> updateMemberRole(String userId, String role); // App role
  Future<void> updateMemberEmail(String userId, String newEmail);
  Future<void> addToTeam(String userId, String teamId, String roleInTeam);
  Future<void> updateTeamMemberRole(String userId, String teamId, String newRole);
  Future<void> removeFromTeam(String userId, String teamId);
  Future<void> forcePasswordChange(String userId);
}

final membersRepositoryProvider = Provider<MembersRepository>((ref) {
  return SupabaseMembersRepository(ref.watch(supabaseClientProvider));
});
