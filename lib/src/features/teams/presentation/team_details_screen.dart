import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../teams/domain/ministry_team.dart';
import '../../teams/data/teams_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../../authentication/data/auth_repository.dart'; // Added for user selection
import '../../../common_widgets/searchable_selection_dialog.dart';

// Provider to fetch a specific team by ID
final teamProvider = FutureProvider.family<MinistryTeam?, String>((ref, id) async {
  final teams = await ref.watch(teamsRepositoryProvider).getTeams();
  try {
    return teams.firstWhere((t) => t.id == id);
  } catch (_) {
    return null;
  }
});

// Provider for available users to add to team
final availableUsersProvider = FutureProvider<List<TeamMember>>((ref) async {
  return ref.read(teamsRepositoryProvider).getAllUsers();
});

class TeamDetailsScreen extends ConsumerWidget {
  final String teamId;

  const TeamDetailsScreen({
    super.key,
    required this.teamId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamValue = ref.watch(teamProvider(teamId));

    return teamValue.when(
      data: (team) {
        if (team == null) {
          return Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(title: Text('Error', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)), backgroundColor: Colors.transparent, iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface)),
            body: Container(
                decoration: AppTheme.getBackgroundDecoration(context),
                child: Center(child: Text('Team not found', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)))),
          );
        }
        return Scaffold(
          extendBodyBehindAppBar: true, 
          body: Container(
            decoration: AppTheme.getBackgroundDecoration(context),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  title: Text(team.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                  centerTitle: true,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  pinned: true,
                  iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                  actions: [
                    IconButton(
                      icon: Icon(Icons.edit, color: Theme.of(context).colorScheme.onSurface),
                      onPressed: () => _showEditTeamDialog(context, ref, team),
                      tooltip: 'Edit Team',
                    ),
                  ],
                  flexibleSpace: Container(
                     decoration: AppTheme.getBackgroundDecoration(context),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16, top: 24, bottom: 16),
                    child: GlassContainer(
                      opacity: 0.1,
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Description',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppTheme.primaryOrange, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(team.description, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                          const SizedBox(height: 24),
                          Text(
                            'Members (${team.members.length})',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppTheme.primaryOrange, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final member = team.members[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: GlassContainer(
                            opacity: 0.05,
                            padding: EdgeInsets.zero,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24),
                                child: Text(member.name.isNotEmpty ? member.name[0] : '?', style: const TextStyle(color: AppTheme.white)),
                              ),
                              title: Text(member.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                              trailing: PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.onSurface),
                                color: Theme.of(context).cardColor,
                                onSelected: (value) async {
                                  if (value == 'remove') {
                                    await ref.read(teamsRepositoryProvider).removeMember(team.id, member.id);
                                    ref.invalidate(teamsListProvider);
                                    ref.invalidate(teamProvider(team.id));
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${member.name} removed')));
                                    }
                                  } else if (value == 'edit') {
                                    _showAddMemberDialog(context, ref, team.id, member);
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit Role', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                                  ),
                                  const PopupMenuItem(
                                    value: 'remove',
                                    child: Text('Remove Member', style: TextStyle(color: AppTheme.errorRed)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: team.members.length,
                    ),
                  ),
                ),
                SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 80)),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.primaryOrange,
            foregroundColor: AppTheme.black,
            onPressed: () {
               _showAddMemberDialog(context, ref, team.id);
            },
            icon: const Icon(Icons.person_add),
            label: const Text('Add Member'),
          ),
        );
      },
      loading: () => Scaffold(
        body: Container(
            decoration: AppTheme.getBackgroundDecoration(context),
            child: const Center(child: CircularProgressIndicator())),
      ),
      error: (e, st) => Scaffold(
        body: Container(
            decoration: AppTheme.getBackgroundDecoration(context),
            child: Center(child: Text('Error: $e', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)))),
      ),
    );
  }

  void _showAddMemberDialog(BuildContext context, WidgetRef ref, String teamId, [TeamMember? memberToEdit]) {
    // Role is now defaulted to 'Member' or ignored in this context as per user request.
    // We only map User -> Team here.
    final isEditing = memberToEdit != null;
    
    TeamMember? selectedUser;

    showDialog(
      context: context,
      builder: (context) {
        return Consumer(
          builder: (context, ref, _) {
            final usersAsync = ref.watch(availableUsersProvider);

            return StatefulBuilder( // Use StatefulBuilder to update dialog state for dropdown changes
              builder: (context, setState) {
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
                        Text(isEditing ? 'Edit Team Member' : 'Add Team Member', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 24),
                        if (isEditing)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Member: ${memberToEdit.name}',
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
                              ),
                            ),
                          )
                        else
                          usersAsync.when(
                            data: (users) {
                                return Column(
                                  children: [
                                    SearchableDropdown<TeamMember>(
                                      value: selectedUser,
                                      items: users,
                                      label: 'Member',
                                      hint: 'Select Member',
                                      getName: (user) => user.name,
                                      getSubtitle: (user) => user.appRole ?? user.id, // Use App Role
                                      onChanged: (user) => setState(() => selectedUser = user),
                                    ),
                                  ],
                                );
                            },
                            loading: () => const Center(child: CircularProgressIndicator()),
                            error: (e, st) => Text('Error loading users: $e', style: const TextStyle(color: AppTheme.errorRed)),
                          ),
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
                                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryOrange, foregroundColor: AppTheme.black),
                                onPressed: () async {
                                  if (isEditing) {
                                       // Edit case logic
                                       final updatedMember = memberToEdit!.copyWith(
                                         role: 'Member', // Default
                                       );
                                       await ref.read(teamsRepositoryProvider).updateMember(teamId, updatedMember);
                                     } else {
                                       if (selectedUser == null) {
                                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a user')));
                                         return;
                                       }
                                       final newMember = TeamMember(
                                         id: selectedUser!.id,
                                         name: selectedUser!.name,
                                         role: 'Member', // Default
                                       );
                                       await ref.read(teamsRepositoryProvider).addMember(teamId, newMember);
                                     }
                                     
                                     ref.invalidate(teamsListProvider);
                                     ref.invalidate(teamProvider(teamId)); 
                                     
                                     if (context.mounted) Navigator.pop(context);
                                  
                                },
                                child: Text(isEditing ? 'Save' : 'Add'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              }
            );
          },
        );
      },
    );
  }

  void _showEditTeamDialog(BuildContext context, WidgetRef ref, MinistryTeam team) {
    showDialog(
      context: context,
      builder: (context) => _EditTeamDialog(team: team),
    );
  }
}

class _EditTeamDialog extends ConsumerStatefulWidget {
  final MinistryTeam team;

  const _EditTeamDialog({super.key, required this.team});

  @override
  ConsumerState<_EditTeamDialog> createState() => _EditTeamDialogState();
}

class _EditTeamDialogState extends ConsumerState<_EditTeamDialog> {
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _roleController;
  late List<String> _roles;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.team.name);
    _descController = TextEditingController(text: widget.team.description);
    _roleController = TextEditingController();
    _roles = List.from(widget.team.roles);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  void _addRole() {
    final newRole = _roleController.text.trim();
    if (newRole.isNotEmpty && !_roles.contains(newRole)) {
      setState(() {
        _roles.add(newRole);
        _roleController.clear();
      });
    }
  }

  void _removeRole(String role) {
    setState(() {
      _roles.remove(role);
    });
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
            Text('Edit Team Settings', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Flexible( // Allow this section to shrink
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nameController,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: InputDecoration(
                        labelText: 'Team Name',
                        labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24))),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _descController,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: InputDecoration(
                        labelText: 'Description',
                        labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24))),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Manage Roles:', style: TextStyle(color: AppTheme.primaryOrange, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: _roles.map((role) {
                        return Chip(
                          label: Text(role),
                          backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                          labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                          deleteIcon: Icon(Icons.close, size: 16, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                          onDeleted: () => _removeRole(role),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _roleController,
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                            decoration: InputDecoration(
                              labelText: 'Add Role',
                              hintText: 'e.g. Vocalist',
                              labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                              hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24))),
                            ),
                            onSubmitted: (_) => _addRole(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle, color: AppTheme.primaryOrange),
                          onPressed: _addRole,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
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
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryOrange, foregroundColor: AppTheme.black),
                  onPressed: () async {
                    final updatedTeam = widget.team.copyWith(
                      name: _nameController.text.trim(),
                      description: _descController.text.trim(),
                      roles: _roles,
                    );
      
                    await ref.read(teamsRepositoryProvider).updateTeam(updatedTeam);
                    ref.invalidate(teamsListProvider);
                    ref.invalidate(teamProvider(widget.team.id)); 
                    if (mounted) Navigator.pop(context);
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
