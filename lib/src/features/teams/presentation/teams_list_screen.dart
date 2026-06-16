import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../teams/domain/ministry_team.dart';
import '../../teams/data/teams_repository.dart';
import '../../../common_widgets/empty_content.dart';
import '../../../common_widgets/error_message_widget.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

class TeamsListScreen extends ConsumerWidget {
  const TeamsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsValue = ref.watch(teamsListProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: teamsValue.when(
          data: (teams) {
            if (teams.isEmpty) {
              return RefreshIndicator(
                onRefresh: () async {
                   return ref.refresh(teamsListProvider.future);
                },
                color: AppTheme.primaryOrange,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                     SliverAppBar(
                      title: Text('Ministry Teams', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                      pinned: true,
                      flexibleSpace: Container(
                         decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.85)),
                      ),
                    ),
                    const SliverFillRemaining(
                      child: Center(
                        child: EmptyContent(
                          title: 'No Teams Found',
                          message: 'Contact an admin to set up ministry teams.',
                          icon: Icons.people_outline,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async {
                 return ref.refresh(teamsListProvider.future);
              },
              color: AppTheme.primaryOrange,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    title: Text('Ministry Teams', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    pinned: true,
                    iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                    flexibleSpace: Container(
                       decoration: AppTheme.getBackgroundDecoration(context),
                    ),
                  ),
                  SliverSafeArea(
                    top: false,
                    bottom: true,
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20), // Bottom 20 for scrolling past FAB
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final team = teams[index];
                            final icon = _getTeamIcon(team.name);
            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GlassContainer(
                                opacity: 0.1,
                                padding: EdgeInsets.zero,
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24),
                                    child: Icon(icon, color: AppTheme.primaryOrange),
                                  ),
                                  title: Text(team.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                                  subtitle: Text('${team.members.length} members', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                                  trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface),
                                  onTap: () => context.push('/teams/${team.id}'),
                                ),
                              ),
                            );
                          },
                          childCount: teams.length,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => ErrorMessageWidget(
            errorMessage: e.toString(),
            onRetry: () => ref.refresh(teamsListProvider),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
          backgroundColor: AppTheme.primaryOrange,
           foregroundColor: AppTheme.black,
           onPressed: () => _showAddTeamDialog(context, ref),
           child: const Icon(Icons.add),
        ),
    );
  }

  IconData _getTeamIcon(String teamName) {
    final lowerName = teamName.toLowerCase();
    if (lowerName.contains('worship')) {
      return Icons.mic;
    } else if (lowerName.contains('host')) {
      return Icons.volunteer_activism; // Open hands / heart in hand
    } else if (lowerName.contains('media')) {
      return Icons.perm_media;
    } else if (lowerName.contains('kids') || lowerName.contains('children')) {
      return Icons.child_care;
    } else {
      return Icons.group;
    }
  }

  void _showAddTeamDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();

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
              Text('New Ministry Team', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              TextField(
                controller: nameController,
                 style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'Team Name',
                  labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                  hintText: 'e.g., Worship Team',
                  hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24))),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                 style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'Description',
                  labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                  hintText: 'e.g., Musicians and vocalists',
                  hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24))),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryOrange,
                      foregroundColor: AppTheme.black,
                    ),
                    onPressed: () {
                      final name = nameController.text.trim();
                      if (name.isNotEmpty) {
                        final newTeam = MinistryTeam(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          name: name,
                          description: descriptionController.text.trim(),
                          members: const [],
                        );
                        ref.read(teamsRepositoryProvider).addTeam(newTeam);
                        ref.invalidate(teamsListProvider); // Refresh the list
                        Navigator.of(context).pop();
                      }
                    },
                    child: const Text('Create'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
