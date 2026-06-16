import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import '../data/services_repository.dart';
import '../domain/service_event.dart';
import '../../../common_widgets/empty_content.dart';
import '../../../common_widgets/error_message_widget.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../../../common_widgets/liquid_confirmation_dialog.dart';

class ServicesListScreen extends ConsumerWidget {
  const ServicesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcomingServicesValue = ref.watch(upcomingServicesProvider);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: upcomingServicesValue.when(
          data: (services) {
            if (services.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                 return ref.refresh(upcomingServicesProvider.future);
              },
              color: AppTheme.primaryOrange,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(), // Ensure scrollable even if empty
                slivers: [
                  SliverAppBar(
                    title: Text('Services', style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.bold)),
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
                    pinned: true,
                     flexibleSpace: Container(
                        decoration: AppTheme.getBackgroundDecoration(context),
                     ),
                  ),
                  SliverFillRemaining(
                    child: Center(
                      child: EmptyContent(
                        title: 'No Services Scheduled',
                        message: 'Get started by creating a new service event.',
                        onPressed: (ref.watch(authStateChangesProvider).asData?.value?.isAdmin ?? false) ? () => context.push('/services/create') : null,
                        actionLabel: (ref.watch(authStateChangesProvider).asData?.value?.isAdmin ?? false) ? 'Create Service' : null,
                      ),
                    ),
                  ),
                ],
              ),
            );
            }
            return RefreshIndicator(
              onRefresh: () async {
                return ref.refresh(upcomingServicesProvider.future);
              },
              color: AppTheme.primaryOrange,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    title: Text('Services', style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.bold)),
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
                    pinned: true,
                     flexibleSpace: Container(
                        decoration: AppTheme.getBackgroundDecoration(context),
                     ),
                  ),
                  SliverSafeArea(
                    top: false,
                    bottom: true,
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final service = services[index];
                            return ServiceListTile(service: service);
                          },
                          childCount: services.length,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryOrange)),
          error: (e, st) => Center(
            child: ErrorMessageWidget(
              errorMessage: e.toString(),
              onRetry: () => ref.refresh(upcomingServicesProvider),
            ),
          ),
        ),
      ),
      floatingActionButton: (ref.watch(authStateChangesProvider).asData?.value?.isAdmin ?? false)
          ? FloatingActionButton(
        backgroundColor: AppTheme.primaryOrange,
        foregroundColor: AppTheme.black,
        onPressed: () => context.push('/services/create'),
        child: const Icon(Icons.add),
      )
          : null,
    );
  }
}

class ServiceListTile extends ConsumerWidget {
  final ServiceEvent service;
  const ServiceListTile({super.key, required this.service});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateFormatted = DateFormat('MMM d').format(service.dateTime);
    final timeFormatted = DateFormat('jm').format(service.dateTime);

    final isVolunteer = ref.watch(authStateChangesProvider).asData?.value?.role == AppRole.volunteer;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GlassContainer(
        opacity: 0.1,
        onTap: () => context.push('/services/${service.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      dateFormatted.split(' ')[0], // Month
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.black, fontSize: 16),
                    ),
                    Text(
                      dateFormatted.split(' ')[1], // Day
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.black, fontSize: 20),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.title,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Theme.of(context).colorScheme.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$timeFormatted • ${service.description ?? "No description"}',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (ref.watch(authStateChangesProvider).asData?.value?.isAdmin ?? false)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.onSurface),
                  color: Theme.of(context).cardColor,
                  onSelected: (value) async {
                       if (value == 'edit') {
                        context.push('/services/create', extra: service);
                     } else if (value == 'delete') {
                        await LiquidConfirmationDialog.show(
                          context,
                          title: 'Delete Service?',
                          content: 'This action cannot be undone.',
                          confirmText: 'Delete',
                          isDestructive: true,
                          onConfirm: () async {
                              await ref.read(servicesRepositoryProvider).deleteService(service.id);
                              ref.invalidate(upcomingServicesProvider);
                          },
                        );
                     }
                  },
                  itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit, color: Theme.of(context).colorScheme.onSurface),
                        title: Text('Edit', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                     const PopupMenuItem<String>(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete, color: AppTheme.errorRed),
                        title: Text('Delete', style: TextStyle(color: AppTheme.errorRed)),
                        contentPadding: EdgeInsets.zero,
                      ),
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
