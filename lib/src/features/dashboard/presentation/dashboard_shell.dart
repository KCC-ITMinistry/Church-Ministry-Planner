import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'dart:io';
import 'dart:math' as math;
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';

class DashboardShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const DashboardShell({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authRepositoryProvider).currentUser;
    final isVolunteer = user?.role == AppRole.volunteer;

    // Define tabs
    // Define tabs
    final allTabs = [
      const NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Home',
      ),
      const NavigationDestination(
        icon: Icon(Icons.calendar_month_outlined),
        selectedIcon: Icon(Icons.calendar_month),
        label: 'Services',
      ),
      const NavigationDestination(
        icon: Icon(Icons.people_outline),
        selectedIcon: Icon(Icons.people),
        label: 'Teams',
      ),
      const NavigationDestination(
        icon: Icon(Icons.manage_accounts_outlined),
        selectedIcon: Icon(Icons.manage_accounts),
        label: 'Members',
      ),
      const NavigationDestination(
        icon: Icon(Icons.event_outlined),
        selectedIcon: Icon(Icons.event),
        label: 'Calendar',
      ),
    ];

    // Filter tabs based on role
    // Teams and Members are ONLY for Admin.
    final isAdmin = user?.isAdmin ?? false;
    
    final visibleTabs = isAdmin
        ? allTabs
        : [allTabs[0], allTabs[1], allTabs[4]]; // Skip Teams (2) and Members (3). Calendar is index 4.

    // Mapping logic: UI Index -> router branch index
    int getRouterBranchIndex(int uiIndex) {
      if (isAdmin) return uiIndex;
      // For non-admin:
      // UI 0 (Home) -> Branch 0
      // UI 1 (Services) -> Branch 1
      // UI 2 (Calendar) -> Branch 4
      if (uiIndex == 2) return 4; 
      return uiIndex;
    }

    // Mapping logic: Router Index -> UI Index (for selectedIndex)
    int getUiIndex(int routerIndex) {
      if (isAdmin) return routerIndex;
      // For non-admin:
      // Branch 0 -> UI 0
      // Branch 1 -> UI 1
      // Branch 4 (Calendar) -> UI 2
      if (routerIndex == 4) return 2;
      return routerIndex;
    }

    void goBranch(int index) {
      navigationShell.goBranch(
        getRouterBranchIndex(index),
        initialLocation: navigationShell.currentIndex == getRouterBranchIndex(index),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 800; // Breakpoint for desktop/web
        final currentUiIndex = getUiIndex(navigationShell.currentIndex);

        if (isDesktop) {
          return Scaffold(
            body: Container(
              decoration: AppTheme.getBackgroundDecoration(context),
              child: Row(
                children: [
                  GlassContainer(
                    opacity: 0.2,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                    padding: EdgeInsets.zero,
                    child: NavigationRail(
                      backgroundColor: Colors.transparent,
                      indicatorColor: theme.primaryColor.withValues(alpha: 0.3),
                      selectedIndex: currentUiIndex,
                      onDestinationSelected: goBranch,
                      labelType: NavigationRailLabelType.all,
                      destinations: visibleTabs.map((d) {
                        // Convert NavigationDestination to NavigationRailDestination
                        return NavigationRailDestination(
                          icon: d.icon,
                          selectedIcon: d.selectedIcon,
                          label: Text(d.label),
                        );
                      }).toList(),
                    ),
                  ),
                  Expanded(
                    child: SafeArea(
                      child: navigationShell,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Mobile Layout
        final double systemBottom = MediaQuery.of(context).viewPadding.bottom;
        const double barHeight = 72.0;
        
        // Calculate the exact obstruction height that lists/FABs should respect
        double totalObstruction;
        if (Platform.isIOS) {
          totalObstruction = barHeight + systemBottom; // Docked - no extra margin
        } else {
          totalObstruction = barHeight + systemBottom + 16.0;
        }

        return Scaffold(
          extendBody: true,
          body: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: MediaQuery.of(context).padding.copyWith(bottom: totalObstruction),
              viewPadding: MediaQuery.of(context).viewPadding.copyWith(bottom: totalObstruction),
            ),
            child: navigationShell,
          ),
          bottomNavigationBar: Padding(
            padding: EdgeInsets.only(
              left: Platform.isIOS ? 0 : 16,
              right: Platform.isIOS ? 0 : 16,
              bottom: Platform.isIOS ? 0 : systemBottom + 16.0,
            ),
            child: GlassContainer(
              blur: 20,
              opacity: 0.2,
              padding: EdgeInsets.only(
                left: 4, 
                right: 4, 
                top: 4, 
                bottom: Platform.isIOS ? systemBottom + 4 : 4,
              ),
              borderRadius: Platform.isIOS 
                ? const BorderRadius.vertical(top: Radius.circular(24))
                : BorderRadius.circular(32),
              child: SizedBox(
                height: barHeight,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: MediaQuery.of(context).size.width - (Platform.isIOS ? 8 : 40),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: visibleTabs.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        final isSelected = currentUiIndex == index;
                        
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _buildNavItem(
                            context, 
                            item, 
                            isSelected, 
                            () => goBranch(index),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem(BuildContext context, NavigationDestination destination, bool isSelected, VoidCallback onTap) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), // Reduced vertical padding
        decoration: isSelected 
            ? BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconTheme(
              data: IconThemeData(
                color: isSelected ? theme.primaryColor : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                size: 24,
              ),
              child: isSelected ? destination.selectedIcon ?? destination.icon : destination.icon,
            ),
            const SizedBox(height: 2), // Reduced gap
            Text(
              destination.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? theme.primaryColor : theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

}

class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title - Coming Soon')),
    );
  }
}
