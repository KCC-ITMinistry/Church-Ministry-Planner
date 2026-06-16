import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/member.dart';
import '../data/members_repository.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import 'members_controller.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../../../common_widgets/liquid_confirmation_dialog.dart';

class EditMemberDialog extends ConsumerStatefulWidget {
  final Member member;

  const EditMemberDialog({super.key, required this.member});

  @override
  ConsumerState<EditMemberDialog> createState() => _EditMemberDialogState();
}

class _EditMemberDialogState extends ConsumerState<EditMemberDialog> {
  late AppRole _selectedRole;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.member.role;
  }

  Future<void> _updateRole(AppRole? newRole) async {
    if (newRole == null || newRole == _selectedRole) return;
    setState(() => _isUpdating = true);
    try {
      await ref.read(membersRepositoryProvider).updateMemberRole(
        widget.member.id, 
        newRole.name,
      );
      setState(() => _selectedRole = newRole);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Role updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating role: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _confirmResetPassword() async {
    final confirm = await LiquidConfirmationDialog.show(
      context,
      title: 'Force Password Change',
      content: 'This will flag the user to change their password immediately upon their next login. \n\nNote: This does NOT change their current password. You must provide them with their current password or reset it manually in the Firebase Console if lost.',
      confirmText: 'Enforce Change',
      isDestructive: true,
      onConfirm: () {}, // Logic handled after await
    );

    if (confirm == true) {
      setState(() => _isUpdating = true);
      try {
        // Only trigger DB flag update
        await ref.read(membersRepositoryProvider).forcePasswordChange(widget.member.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User flagged for forced password change.')));
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      } finally {
        if (mounted) setState(() => _isUpdating = false);
      }
    }
  }



  Future<void> _removeFromTeam(String teamId) async {
     setState(() => _isUpdating = true);
     try {
       await ref.read(membersRepositoryProvider).removeFromTeam(widget.member.id, teamId);
     } catch (e) {
       if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Error removing from team: $e')),
         );
       }
     } finally {
       ref.invalidate(memberTeamsProvider(widget.member.id));
       if (mounted) setState(() => _isUpdating = false);
     }
  }

  @override
  Widget build(BuildContext context) {
    final memberTeamsAsync = ref.watch(memberTeamsProvider(widget.member.id));
    final allTeamsAsync = ref.watch(allTeamsProvider);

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
            // Title
            Text('Edit Member: ${widget.member.name}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
            const SizedBox(height: 16),
            
            // Content
            Flexible(
              child: SingleChildScrollView(
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. App Role
                      Text('App Access Role', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
                      Consumer(
                        builder: (context, ref, child) {
                          final currentUser = ref.watch(authRepositoryProvider).currentUser;
                          final availableRoles = AppRole.values.where((role) {
                            // Only IT Admins can see/assign IT Admin role
                            if (role == AppRole.itAdmin && currentUser?.role != AppRole.itAdmin) {
                              return false;
                            }
                            return true;
                          }).toList();
                          
                          return DropdownButton<AppRole>(
                            value: _selectedRole,
                            dropdownColor: Theme.of(context).cardColor,
                            isExpanded: true,
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                            items: availableRoles.map((role) {
                              return DropdownMenuItem(
                                value: role,
                                child: Text(
                                  role == AppRole.volunteer ? 'VOLUNTEER' : 
                                  role == AppRole.coLeader ? 'CO-LEADER' : 
                                  role == AppRole.keyLeader ? 'KEY LEADER' :
                                  role == AppRole.impactLeader ? 'IMPACT LEADER' :
                                  role.name.toUpperCase()
                                ),
                              );
                            }).toList(),
                            onChanged: _isUpdating ? null : _updateRole,
                            underline: Container(height: 1, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2)),
                          );
                        }
                      ),
                      const SizedBox(height: 24),
                      
                      // 2. Ministry Teams
                      Text('Ministry Teams', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
                      const SizedBox(height: 8),
                      
                       // Current Teams List
                      memberTeamsAsync.when(
                        data: (assignments) {
                          if (assignments.isEmpty) return Text('No active teams', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3), fontStyle: FontStyle.italic));
                          return Column(
                            children: assignments.map((assignment) => Card(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5), // reduced opacity for glass feel
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                dense: true,
                                title: Text(assignment.teamName, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                                subtitle: Text(assignment.role, style: const TextStyle(color: AppTheme.primaryOrange)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.edit, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.54)),
                                      onPressed: _isUpdating ? null : () {
                                        final allTeams = allTeamsAsync.asData?.value ?? [];
                                        // Find team to get roles
                                        final team = allTeams.where((t) => t.id == assignment.teamId).firstOrNull;
                                        final roles = team?.roles.isNotEmpty == true ? team!.roles : ['Member'];
            
                                        _showRolePicker(
                                          teamId: assignment.teamId, 
                                          teamName: assignment.teamName,
                                          currentRole: assignment.role,
                                          availableRoles: roles,
                                          isEditing: true
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.close, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.54)),
                                      onPressed: _isUpdating ? null : () => _removeFromTeam(assignment.teamId),
                                    ),
                                  ],
                                ),
                              ),
                            )).toList(),
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('Error: $e', style: const TextStyle(color: AppTheme.errorRed)),
                      ),
                      
                      const SizedBox(height: 16),
                      const Divider(color: Colors.white24),
                       const SizedBox(height: 16),
                      
                       // Add to Team
                       allTeamsAsync.when(
                         data: (allTeams) {
                           return OutlinedButton.icon(
                             icon: const Icon(Icons.add, color: AppTheme.primaryOrange),
                             label: const Text('Add to Team', style: TextStyle(color: AppTheme.primaryOrange)),
                             style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.primaryOrange)),
                             onPressed: _isUpdating ? null : () {
                               // Show dialog to pick team AND role
                               _showAddToTeamDialog(context, allTeams);
                             },
                           );
                         },
                         loading: () => const SizedBox(),
                         error: (_,__) => const SizedBox(),
                       ),
                       
                       const SizedBox(height: 16),
                       const Divider(color: Colors.white24),
                       
                       // Admin Actions: Reset Password
                       ListTile(
                         contentPadding: EdgeInsets.zero,
                         title: Text('Security', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
                         subtitle: TextButton.icon(
                           style: TextButton.styleFrom(
                             alignment: Alignment.centerLeft,
                             padding: EdgeInsets.zero,
                             foregroundColor: AppTheme.errorRed,
                           ),
                           icon: const Icon(Icons.lock_reset, size: 18),
                           label: const Text('Force Password Change'),
                           onPressed: _isUpdating ? null : _confirmResetPassword,
                         ),
                       ),
                    ],
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done', style: TextStyle(color: AppTheme.primaryOrange)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddToTeamDialog(BuildContext context, List<MinistryTeam> allTeams) {
    String? selectedTeamId;
    List<String> currentRoles = [];
    String selectedRole = 'Member';
    
    showDialog(
      context: context, 
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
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
                  Text('Add to Team', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
                  const SizedBox(height: 24),
                  
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Team', 
                      labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3))),
                    ),
                    dropdownColor: Theme.of(context).cardColor,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                    items: allTeams.map((t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(),
                    onChanged: (val) {
                      final team = allTeams.firstWhere((t) => t.id == val);
                      setDialogState(() {
                        selectedTeamId = val;
                        currentRoles = team.roles.isNotEmpty ? team.roles : ['Member'];
                        selectedRole = currentRoles.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Role', 
                      labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3))),
                    ),
                    dropdownColor: Theme.of(context).cardColor,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                    value: selectedRole,
                    items: currentRoles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (val) => setDialogState(() => selectedRole = val!),
                  ),
                  
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)))),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: selectedTeamId == null ? null : () {
                          Navigator.pop(context);
                          _addToTeam(selectedTeamId!, selectedRole);
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryOrange, foregroundColor: AppTheme.black),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }
      )
    );
  }

  void _showRolePicker({
    required String teamId,
    required String teamName, 
    required String currentRole,
    required List<String> availableRoles,
    required bool isEditing,
  }) {
    String selectedRole = currentRole;
    if (!availableRoles.contains(selectedRole)) {
       availableRoles = [...availableRoles, selectedRole]; 
    }

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
         backgroundColor: Colors.transparent,
         insetPadding: const EdgeInsets.all(24),
         child: GlassContainer(
           borderRadius: BorderRadius.circular(28),
           padding: const EdgeInsets.all(24),
           child: Column(
             mainAxisSize: MainAxisSize.min,
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Text(isEditing ? 'Edit Role in $teamName' : 'Select Role', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
               const SizedBox(height: 24),
               
               DropdownButtonFormField<String>(
                  dropdownColor: Theme.of(context).cardColor,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  decoration: InputDecoration(
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3))),
                  ),
                  value: selectedRole,
                  items: availableRoles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (val) => selectedRole = val!,
               ),
               
               const SizedBox(height: 32),
               Row(
                 mainAxisAlignment: MainAxisAlignment.end,
                 children: [
                   TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)))),
                   const SizedBox(width: 8),
                   TextButton(
                     onPressed: () {
                       Navigator.pop(context);
                       if (isEditing) {
                         _updateTeamRole(teamId, selectedRole);
                       }
                     },
                     child: const Text('Save', style: TextStyle(color: AppTheme.primaryOrange)),
                   )
                 ],
               ),
             ],
           ),
         ),
      ),
    );
  }

  Future<void> _addToTeam(String teamId, String role) async {
     setState(() => _isUpdating = true);
     try {
       await ref.read(membersRepositoryProvider).addToTeam(widget.member.id, teamId, role);
     } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
     } finally {
       ref.invalidate(memberTeamsProvider(widget.member.id));
       if (mounted) setState(() => _isUpdating = false);
     }
  }

  Future<void> _updateTeamRole(String teamId, String newRole) async {
     setState(() => _isUpdating = true);
     try {
       await ref.read(membersRepositoryProvider).updateTeamMemberRole(widget.member.id, teamId, newRole);
     } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
     } finally {
       ref.invalidate(memberTeamsProvider(widget.member.id));
       if (mounted) setState(() => _isUpdating = false);
     }
  }


}
