import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../communication/domain/announcement.dart';
import '../../communication/data/communication_repository.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import '../../../common_widgets/error_message_widget.dart';
import '../../../common_widgets/empty_content.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../../../common_widgets/liquid_confirmation_dialog.dart';

class AnnouncementsListScreen extends ConsumerWidget {
  const AnnouncementsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcementsValue = ref.watch(announcementsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: RefreshIndicator(
          onRefresh: () async {
            return ref.refresh(announcementsProvider.future);
          },
          color: AppTheme.primaryOrange,
           child: CustomScrollView(
             physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                title: Text('Announcements', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                pinned: true,
                centerTitle: false,
                iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                flexibleSpace: Container(
                  decoration: AppTheme.getBackgroundDecoration(context),
                ),
              ),
              announcementsValue.when(
                data: (announcements) {
                   if (announcements.isEmpty) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: EmptyContent(
                          title: 'No Announcements',
                          message: 'Posted announcements will appear here.',
                          icon: Icons.notifications_off,
                         ),
                      ),
                    );
                  }
                   return SliverSafeArea(
                    top: false,
                    bottom: true,
                    sliver: SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(top: 16, bottom: 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final announcement = announcements[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: GlassContainer(
                                opacity: 0.1,
                                child: ExpansionTile(
                                  collapsedIconColor: Theme.of(context).colorScheme.onSurface,
                                  iconColor: AppTheme.primaryOrange,
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                    child: Icon(Icons.notifications, color: Theme.of(context).colorScheme.onSurface),
                                  ),
                                  title: Text(announcement.title, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                                  subtitle: Text(
                                    '${announcement.authorName} • ${DateFormat.yMMMd().add_jm().format(announcement.dateTime)}',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                                  ),
                                  trailing: ref.watch(authStateChangesProvider).asData?.value?.role != AppRole.volunteer
                                      ? PopupMenuButton<String>(
                                          icon: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.onSurface),
                                          color: Theme.of(context).cardColor,
                                          onSelected: (value) async {
                                            if (value == 'edit') {
                                              context.push('/announcements/create', extra: announcement);
                                            } else if (value == 'delete') {
                                               await LiquidConfirmationDialog.show(
                                                 context,
                                                 title: 'Delete Announcement?',
                                                 content: 'This action cannot be undone.',
                                                 confirmText: 'Delete',
                                                 isDestructive: true,
                                                 onConfirm: () async {
                                                   await ref.read(communicationRepositoryProvider).deleteAnnouncement(announcement.id);
                                                   ref.invalidate(announcementsProvider);
                                                 },
                                               );
                                            }
                                          },
                                          itemBuilder: (context) => [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: ListTile(
                                                leading: Icon(Icons.edit, color: Theme.of(context).colorScheme.onSurface, size: 20),
                                                title: Text('Edit', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                                                contentPadding: EdgeInsets.zero,
                                              ),
                                            ),
                                            const PopupMenuItem(
                                              value: 'delete',
                                              child: ListTile(
                                                leading: Icon(Icons.delete, color: AppTheme.errorRed, size: 20),
                                                title: Text('Delete', style: TextStyle(color: AppTheme.errorRed)),
                                                contentPadding: EdgeInsets.zero,
                                              ),
                                            ),
                                          ],
                                        )
                                      : null,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Text(
                                        announcement.message,
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          childCount: announcements.length,
                        ),
                      ),
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
                error: (error, stack) => SliverFillRemaining(
                  child: Center(
                    child: ErrorMessageWidget(
                       errorMessage: error.toString(),
                       onRetry: () => ref.refresh(announcementsProvider),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: ref.watch(authStateChangesProvider).asData?.value?.role == AppRole.volunteer
          ? null
          : FloatingActionButton(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: AppTheme.black,
              onPressed: () {
                context.push('/announcements/create');
              },
              child: const Icon(Icons.add),
            ),
    );
  }
}
