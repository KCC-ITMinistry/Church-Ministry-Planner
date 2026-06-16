import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../services/domain/service_event.dart';
import '../../services/data/services_repository.dart';
import '../../teams/domain/ministry_team.dart';
import '../../teams/data/teams_repository.dart';
import '../domain/schedule_assignment.dart';
import '../data/scheduling_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import '../../../common_widgets/searchable_selection_dialog.dart';

// Provider to fetch a specific service
final serviceProvider = FutureProvider.family<ServiceEvent?, String>((ref, id) async {
  final services = await ref.watch(servicesRepositoryProvider).getUpcomingServices();
  try {
    return services.firstWhere((s) => s.id == id);
  } catch (_) {
    return null;
  }
});

class ServiceDetailsScreen extends ConsumerWidget {
  final String serviceId;

  const ServiceDetailsScreen({super.key, required this.serviceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serviceValue = ref.watch(serviceProvider(serviceId));
    final assignmentsValue = ref.watch(serviceAssignmentsProvider(serviceId));
    final teamsValue = ref.watch(teamsListProvider);
    
    final user = ref.watch(authRepositoryProvider).currentUser;
    final isLeaderRole = user?.isLeader ?? false;
    final isAdmin = user?.isAdmin ?? false;

    List<MinistryTeam> getLeadingTeams(List<MinistryTeam> teams) {
      if (user == null) return [];
      if (isAdmin || user.isImpactLeader) return teams;
      
      return teams.where((team) {
         return team.members.any((m) => m.id == user.uid && m.role.toLowerCase().contains('lead'));
      }).toList();
    }

    return serviceValue.when(
      data: (service) {
        if (service == null) return const Scaffold(body: Center(child: Text('Service not found')));
        
        final allTeams = teamsValue.asData?.value ?? [];
        final leadingTeams = getLeadingTeams(allTeams);
        // Show button if Admin OR if they have the Leader AppRole (we'll check team leadership on press)
        // OR if they are effectively leading a team even if not AppRole.leader
        final canAdd = isAdmin || isLeaderRole || leadingTeams.isNotEmpty;

        return Scaffold(
          extendBodyBehindAppBar: true,
          body: Container(
            decoration: AppTheme.getBackgroundDecoration(context),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  elevation: 0,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                   flexibleSpace: Container(
                     decoration: AppTheme.getBackgroundDecoration(context),
                  ),
                  iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       Text(service.title, style: TextStyle(fontSize: 16, color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                      Text(
                        DateFormat.yMMMd().add_jm().format(service.dateTime),
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
                _buildPlanSlivers(context, ref, assignmentsValue, teamsValue, user),
              ],
            ),
          ),
           floatingActionButton: canAdd
               ? FloatingActionButton.extended(
                   onPressed: () {
                      final isImpactLeader = user?.isImpactLeader ?? false;
                      if (!isAdmin && !isImpactLeader && leadingTeams.isEmpty) {
                        showDialog(
                          context: context,
                          builder: (context) => Dialog(
                            backgroundColor: Colors.transparent,
                            insetPadding: const EdgeInsets.all(24),
                            child: GlassContainer(
                              borderRadius: BorderRadius.circular(28),
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Access Restricted', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
                                  const SizedBox(height: 16),
                                  Text('You are registered as a Leader, but you are not currently assigned as a leader to any Ministry Team for this service/event.', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8))),
                                  const SizedBox(height: 24),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK', style: TextStyle(color: AppTheme.primaryOrange))),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                        return;
                      }
                      _showAddAssignmentDialog(context, ref, leadingTeams);
                   },
                   backgroundColor: AppTheme.primaryOrange,
                   foregroundColor: AppTheme.black,
                   label: const Text('Add Person'),
                   icon: const Icon(Icons.person_add),
                 )
               : null,
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, st) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }

  Widget _buildPlanSlivers(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<ScheduleAssignment>> assignmentsValue,
    AsyncValue<List<MinistryTeam>> teamsValue,
    AppUser? user,
  ) {
    return assignmentsValue.when(
      data: (assignments) {
        return teamsValue.when(
          data: (teams) {
            return SliverSafeArea(
              bottom: true,
              sliver: SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(top: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final team = teams[index];
                      final teamAssignments = assignments.where((a) => a.teamId == team.id).toList();

                      return GlassContainer(
                        opacity: 0.1,
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                team.name,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryOrange,
                                    ),
                              ),
                            ),
                            Divider(height: 1, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
                            if (teamAssignments.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text('No assignments yet', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.54))),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: teamAssignments.map((assignment) {
                                    final isAdmin = user?.isAdmin ?? false;
                                    final isImpactLeader = user?.isImpactLeader ?? false;
                                    final isTeamLeader = team.members.any((m) => m.id == user?.uid && m.role.toLowerCase().contains('lead'));
                                    final canEdit = isAdmin || isImpactLeader || isTeamLeader;
                                    
                                    return InkWell(
                                      onTap: canEdit ? () => _showEditAssignmentDialog(context, ref, assignment, team) : null,
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: isAdmin ? AppTheme.primaryOrange.withOpacity(0.5) : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CircleAvatar(
                                              radius: 14,
                                              backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24),
                                              child: Text(
                                                assignment.memberName.isNotEmpty ? assignment.memberName[0] : '?',
                                                style: const TextStyle(fontSize: 12, color: AppTheme.white)
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(assignment.memberName, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 13, fontWeight: FontWeight.bold)),
                                                Text(assignment.role, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 11)),
                                              ],
                                            ),
                                            const SizedBox(width: 8),
                                            _buildStatusIcon(context, assignment.status, size: 16),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                    childCount: teams.length,
                  ),
                ),
              ),
            );
          },
          loading: () => const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))),
          error: (e, st) => SliverToBoxAdapter(child: Center(child: Text('Error loading teams: $e', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)))),
        );
      },
      loading: () => const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))),
      error: (e, st) => SliverToBoxAdapter(child: Center(child: Text('Error loading assignments: $e', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)))),
    );
  }

  Widget _buildStatusIcon(BuildContext context, AssignmentStatus status, {double? size}) {
    Color color;
    switch (status) {
      case AssignmentStatus.confirmed:
        color = AppTheme.accentGreen;
        break;
      case AssignmentStatus.declined:
        color = AppTheme.errorRed;
        break;
      case AssignmentStatus.pending:
      default:
        color = Colors.grey;
        break;
    }

    final double dotSize = size ?? 12.0;

    return Container(
      width: dotSize,
      height: dotSize,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        gradient: RadialGradient(
          colors: [
            color.withOpacity(0.7),
            color,
          ],
          center: Alignment.topLeft,
          radius: 1.2,
        ),
      ),
    );
  }

  void _showAddAssignmentDialog(
    BuildContext context,
    WidgetRef ref,
    List<MinistryTeam> teams,
  ) {
    showDialog(
      context: context,
      builder: (context) => AddAssignmentDialog(
          serviceId: serviceId, teams: teams),
    );
  }

  void _showEditAssignmentDialog(
    BuildContext context,
    WidgetRef ref,
    ScheduleAssignment assignment,
    MinistryTeam team,
  ) {
    showDialog(
      context: context,
      builder: (context) => EditAssignmentDialog(
        assignment: assignment,
        team: team,
      ),
    );
  }


}

class EditAssignmentDialog extends ConsumerStatefulWidget {
  final ScheduleAssignment assignment;
  final MinistryTeam team;

  const EditAssignmentDialog({
    super.key,
    required this.assignment,
    required this.team,
  });

  @override
  ConsumerState<EditAssignmentDialog> createState() => _EditAssignmentDialogState();
}

class _EditAssignmentDialogState extends ConsumerState<EditAssignmentDialog> {
  late String _selectedRole;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.assignment.role;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit Assignment', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text('Member: ${widget.assignment.memberName}', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              dropdownColor: Theme.of(context).cardColor,
              decoration: InputDecoration(
                labelText: 'Role',
                labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24))),
              ),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              value: widget.team.roles.isEmpty 
                  ? _selectedRole 
                  : (widget.team.roles.contains(_selectedRole) ? _selectedRole : widget.team.roles.first),
              items: widget.team.roles.isNotEmpty 
                  ? widget.team.roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList()
                  : ['Member', 'Leader', 'Ministry Leader'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (val) => setState(() => _selectedRole = val!),
            ),
            const SizedBox(height: 24),
            if (_isDeleting)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () async {
                      setState(() => _isDeleting = true);
                      try {
                        await ref.read(schedulingRepositoryProvider).deleteAssignment(widget.assignment.id);
                        // Invalidate provider to refresh list
                        ref.invalidate(serviceAssignmentsProvider(widget.assignment.serviceId));
                        if (mounted) Navigator.pop(context);
                      } catch (e) {
                         if (mounted) {
                            setState(() => _isDeleting = false);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                         }
                      }
                    },
                    child: const Text('Remove', style: TextStyle(color: AppTheme.errorRed)),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryOrange,
                      foregroundColor: AppTheme.black,
                    ),
                    onPressed: () async {
                       // Update logic
                       final updated = widget.assignment.copyWith(role: _selectedRole);
                       try {
                          await ref.read(schedulingRepositoryProvider).updateAssignment(updated);
                           ref.invalidate(serviceAssignmentsProvider(widget.assignment.serviceId));
                          if (mounted) Navigator.pop(context);
                       } catch (e) {
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                       }
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class AddAssignmentDialog extends ConsumerStatefulWidget {
  final String serviceId;
  final List<MinistryTeam> teams;

  const AddAssignmentDialog({
    super.key,
    required this.serviceId,
    required this.teams,
  });

  @override
  ConsumerState<AddAssignmentDialog> createState() => _AddAssignmentDialogState();
}

class _AddAssignmentDialogState extends ConsumerState<AddAssignmentDialog> {
  MinistryTeam? _selectedTeam;
  TeamMember? _selectedMember;
  String? _selectedRole;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Schedule Volunteer', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            SearchableDropdown<MinistryTeam>(
              value: _selectedTeam,
              items: widget.teams,
              label: 'Team',
              hint: 'Select Team',
              getName: (team) => team.name,
              onChanged: (val) {
                setState(() {
                  _selectedTeam = val;
                  _selectedMember = null;
                  _selectedRole = null; // Reset role
                });
              },
            ),
            const SizedBox(height: 16),
            if (_selectedTeam != null) ...[
              SearchableDropdown<TeamMember>(
                value: _selectedMember,
                items: _selectedTeam!.members,
                label: 'Member',
                hint: 'Select Member',
                getName: (member) => member.name,
                getSubtitle: (member) => member.appRole ?? member.role, // Use App Role if available, else Team Role
                onChanged: (val) => setState(() {
                  _selectedMember = val;
                }),
              ),
              const SizedBox(height: 16),
               // Role Selection
               SearchableDropdown<String>(
                 value: _selectedTeam!.roles.contains(_selectedRole) ? _selectedRole : null,
                 items: _selectedTeam!.roles.isNotEmpty 
                     ? _selectedTeam!.roles 
                     : ['Member', 'Leader', 'Ministry Leader'],
                 label: 'Role',
                 hint: 'Select Role',
                 getName: (role) => role,
                 onChanged: (val) => setState(() => _selectedRole = val),
               ),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    foregroundColor: AppTheme.black,
                  ),
                  onPressed: (_selectedTeam != null && _selectedMember != null && (_selectedRole != null || (_selectedTeam!.roles.isEmpty && _selectedMember?.role != null)))
                      ? () async {
                          final roleToUse = _selectedRole ?? _selectedMember!.role;
                          
                          final assignment = ScheduleAssignment(
                            id: const Uuid().v4(),
                            serviceId: widget.serviceId,
                            teamId: _selectedTeam!.id,
                            memberId: _selectedMember!.id,
                            memberName: _selectedMember!.name,
                            role: roleToUse, 
                            status: AssignmentStatus.pending,
                          );
        
                          try {
                            await ref.read(schedulingRepositoryProvider).createAssignment(assignment);
                            ref.invalidate(serviceAssignmentsProvider(widget.serviceId));
                            if (mounted) Navigator.pop(context);
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString().replaceAll('Exception: ', '')),
                                  backgroundColor: AppTheme.errorRed,
                                ),
                              );
                            }
                          }
                        }
                      : null,
                  child: const Text('Add'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
