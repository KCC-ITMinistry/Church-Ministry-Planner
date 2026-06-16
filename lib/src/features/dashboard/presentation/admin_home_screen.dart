import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'widgets/next_service_widget.dart';
import 'widgets/volunteer_stats_widget.dart';
import 'widgets/recent_announcements_widget.dart';
import '../../scheduling/presentation/widgets/schedule_requests_widget.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/data/auth_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../../services/data/services_repository.dart';
import '../../communication/data/communication_repository.dart';
import '../../scheduling/data/scheduling_repository.dart';
import '../../scheduling/domain/schedule_assignment.dart';

class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authRepo = ref.watch(authRepositoryProvider);
    final user = authRepo.currentUser;
    final role = user?.role ?? AppRole.admin;

    // Listen for new assignments to notify the user
    if (user != null) {
      /*
      ref.listen<AsyncValue<List<ScheduleAssignment>>>(
        // userAssignmentsProvider(user.uid), // Temporarily disabled until provider name is confirmed
        // ref.refresh(upcomingServicesProvider.future),
        (previous, next) {
          next.whenData((currentList) {
            previous?.whenData((prevList) {
              // Check if we have a NEW pending assignment
              final prevPending = prevList.where((a) => a.status == AssignmentStatus.pending).length;
              final currPending = currentList.where((a) => a.status == AssignmentStatus.pending).length;
              
              if (currPending > prevPending) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('You have been scheduled for a new service! check "My Schedule".'),
                    backgroundColor: AppTheme.accentBlue,
                    duration: Duration(seconds: 4),
                  ),
                );
              }
            });
          });
        },
      );
      */
    }

    return Scaffold(
      extendBodyBehindAppBar: true, 
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: RefreshIndicator(
          onRefresh: () async {
            // Refresh dashboard data sources
            await Future.wait([
               // Note: .future ensures we wait for the fetch to complete
               ref.refresh(upcomingServicesProvider.future),
               ref.refresh(announcementsProvider.future),
               // If there were stats or assignments providers, refresh them here too
            ]);
          },
          color: AppTheme.primaryOrange,
           child: CustomScrollView(
             physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                title: Text(_getTitleForRole(role), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                centerTitle: false,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                pinned: true,
                actions: [
                  IconButton(
                    icon: Icon(Icons.account_circle, color: Theme.of(context).colorScheme.onSurface),
                    tooltip: 'Profile & Settings',
                    onPressed: () {
                      context.push('/settings');
                    },
                  ),
                  ..._buildAppBarActionsForRole(context, role), // Dynamically add actions based on role
                ],
                 flexibleSpace: Container(
                   decoration: AppTheme.getBackgroundDecoration(context),
                ),
              ),
              SliverSafeArea(
                bottom: false,
                sliver: SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
                    child: _buildRoleSpecificContent(context, role),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getTitleForRole(AppRole role) {
    switch (role) {
      case AppRole.keyLeader:
      case AppRole.impactLeader:
      case AppRole.coLeader:
        return 'Leader Dashboard';
      case AppRole.volunteer:
        return 'Church Ministry Planner';
      case AppRole.admin:
      default:
        return 'Admin Dashboard';
    }
  }

  Widget _buildBodyForRole(BuildContext context, AppRole role) {
    // Add dynamic bottom padding to account for the floating navigation bar
    final bottomPadding = MediaQuery.of(context).padding.bottom + 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.only(left: 16.0, right: 16.0, top: 8.0, bottom: bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRoleSpecificContent(context, role),
        ],
      ),
    );
  }

  Widget _buildRoleSpecificContent(BuildContext context, AppRole role) {
    switch (role) {
      case AppRole.keyLeader:
      case AppRole.impactLeader:
      case AppRole.coLeader:
        return _buildLeaderContent(context);
      case AppRole.volunteer:
        return _buildVolunteerContent(context);
      case AppRole.admin:
      default:
        return _buildAdminContent(context);
    }
  }

  Widget _buildAdminContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overview',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        const NextServiceWidget(),
        const SizedBox(height: 16),
        const VolunteerStatsWidget(),
        const SizedBox(height: 16),
        const RecentAnnouncementsWidget(),
        const SizedBox(height: 32),
        Text(
          'Analytics & Management',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 800;
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: isDesktop ? 4 : 2, // Adaptive columns
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _buildManagementCard(context, 'Analytics', Icons.analytics, '/analytics'),
                _buildManagementCard(context, 'Hall of Fame', Icons.emoji_events, '/recognition'),
                _buildManagementCard(context, 'New Service', Icons.add_circle_outline, '/services/create'),
                _buildManagementCard(context, 'Announce', Icons.campaign, '/announcements/create'),
                _buildManagementCard(context, 'Documents', Icons.folder_open, '/documents'),
                _buildManagementCard(context, 'Check-in', Icons.how_to_reg, '/attendance'),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildLeaderContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScheduleRequestsWidget(),
        const SizedBox(height: 12),
        const NextServiceWidget(),
        const SizedBox(height: 24),
        const RecentAnnouncementsWidget(),
        const SizedBox(height: 24),
        Text('Team Management', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 800;
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: isDesktop ? 4 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                // _buildManagementCard(context, 'View Teams', Icons.people, '/teams', color: Theme.of(context).primaryColor), // Removed per user request
                _buildManagementCard(context, 'Check-in', Icons.how_to_reg, '/attendance', color: AppTheme.accentBlue),
                _buildManagementCard(context, 'Resources', Icons.folder_open, '/documents', color: AppTheme.primaryOrange),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildVolunteerContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScheduleRequestsWidget(),
        const SizedBox(height: 12),
        const NextServiceWidget(),
        const SizedBox(height: 24),
        const RecentAnnouncementsWidget(),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 800;
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: isDesktop ? 4 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                 _buildManagementCard(context, 'Resources', Icons.folder_copy, '/documents'),
                  // Hall of Fame disabled for volunteers
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildManagementCard(BuildContext context, String title, IconData icon, String route, {Color? color}) {
    final cardColor = color ?? Theme.of(context).colorScheme.onSurface;
    return GlassContainer(
      opacity: 0.1,
      padding: EdgeInsets.zero,
      onTap: () => context.push(route),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: Theme.of(context).primaryColor),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAppBarActionsForRole(BuildContext context, AppRole role) {
    // User requested removal of "New Service" icon next to profile. 
    // Keeping method structure if needed later, but returning empty for now.
    return [];
  }
}

