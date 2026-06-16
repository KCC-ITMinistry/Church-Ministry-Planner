import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/members_repository.dart';
import '../domain/member.dart';

final membersListProvider = StreamProvider<List<Member>>((ref) {
  final repository = ref.watch(membersRepositoryProvider);
  return repository.watchMembers();
});

final allTeamsProvider = StreamProvider<List<MinistryTeam>>((ref) {
  final repository = ref.watch(membersRepositoryProvider);
  return repository.watchAllTeams();
});

final memberTeamsProvider = StreamProvider.family<List<MemberTeamAssignment>, String>((ref, userId) {
  final repository = ref.watch(membersRepositoryProvider);
  return repository.watchMemberTeams(userId);
});
