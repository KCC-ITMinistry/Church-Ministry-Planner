import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/services/domain/service_event.dart';
import '../features/communication/domain/announcement.dart';
import '../features/authentication/data/auth_repository.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../features/authentication/presentation/create_user_screen.dart';
import '../features/splash/presentation/splash_screen.dart';
import '../features/dashboard/presentation/dashboard_shell.dart';
import '../features/authentication/presentation/change_password_screen.dart';

import '../features/dashboard/presentation/admin_home_screen.dart';
import '../features/services/presentation/services_list_screen.dart';
import '../features/services/presentation/create_service_screen.dart';
import '../features/teams/presentation/teams_list_screen.dart';
import '../features/teams/presentation/team_details_screen.dart';
import '../features/scheduling/presentation/service_details_screen.dart';
import '../features/communication/presentation/announcements_list_screen.dart';
import '../features/communication/presentation/create_announcement_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/media/presentation/documents_screen.dart';
import '../features/attendance/presentation/attendance_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/managed_app_content_screen.dart';
import '../features/members/presentation/members_screen.dart';
import '../features/analytics/presentation/analytics_dashboard_screen.dart';
import '../features/recognition/presentation/recognition_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final goRouterProvider = Provider<GoRouter>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isLoggedIn = authRepository.currentUser != null;
      final mustChangePassword = authRepository.currentUser?.mustChangePassword ?? false;
      final isLoggingIn = state.uri.path == '/login';
      final isSplash = state.uri.path == '/splash';
      final isChangePassword = state.uri.path == '/change-password';

      print('DEBUG: Redirect Check. LoggedIn: $isLoggedIn, Path: ${state.uri.path}');

      if (isSplash) {
        return null;
      }

      if (!isLoggedIn) {
        return isLoggingIn ? null : '/login';
      }

      if (isLoggedIn && mustChangePassword) {
        if (!isChangePassword) return '/change-password';
        return null; // Stay on change password
      }

      if (isLoggedIn && isChangePassword && !mustChangePassword) {
        return '/'; // Can't visit if not required
      }

      if (isLoggedIn && isLoggingIn) {
        return '/';
      }
      return null;
    },
    refreshListenable: GoRouterRefreshStream(authRepository.authStateChanges()),
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return DashboardShell(navigationShell: navigationShell);
        },
        branches: [
          // Home Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const AdminHomeScreen(),
              ),
            ],
          ),
          // Services Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/services',
                builder: (context, state) => const ServicesListScreen(),
                routes: [
                   GoRoute(
                    path: 'create',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final service = state.extra as ServiceEvent?;
                      return CreateServiceScreen(serviceToEdit: service);
                    },
                   ),
                   GoRoute(
                     path: ':id',
                     parentNavigatorKey: rootNavigatorKey,
                     builder: (context, state) {
                       final id = state.pathParameters['id']!;
                       return ServiceDetailsScreen(serviceId: id);
                     },
                   ),
                ],
              ),
            ],
          ),
          // Teams Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/teams',
                builder: (context, state) => const TeamsListScreen(),
                routes: [
                   GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                       final id = state.pathParameters['id']!;
                       return TeamDetailsScreen(teamId: id);
                    },
                   ),
                ],
              ),
            ],
          ),

          // Members Branch (Admin Only - Logic handled in shell, mostly)
           StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/members',
                builder: (context, state) => const MembersScreen(),
                routes: [
                  GoRoute(
                    path: 'create',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const CreateUserScreen(),
                  ),
                ],
              ),
            ],
          ),
          // Calendar Branch
           StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
        ],
      ),
      // Communication / Announcements (accessed via push, not a tab, but routed at root)
      GoRoute(
        path: '/announcements',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AnnouncementsListScreen(),
        routes: [
           GoRoute(
            path: 'create',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final announcement = state.extra as Announcement?;
              return CreateAnnouncementScreen(announcementToEdit: announcement);
            },
           ),
        ],
      ),
      // Documents / Media (accessed via push)
      GoRoute(
        path: '/documents',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DocumentsScreen(),
      ),
      // Attendance (accessed via push)
      GoRoute(
        path: '/attendance',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AttendanceScreen(),
      ),

      // Settings (accessed via push)
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
        routes: [
           GoRoute(
             path: 'manage-content',
             builder: (context, state) => const ManagedAppContentScreen(),
           ),
        ],
      ),
      GoRoute(
        path: '/analytics',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AnalyticsDashboardScreen(),
      ),
      GoRoute(
        path: '/recognition',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RecognitionScreen(),
      ),
    ],
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
      (dynamic _) {
        print('DEBUG: GoRouterRefreshStream received event. Notifying listeners.');
        notifyListeners();
      },
      onError: (e) {
         print('DEBUG: GoRouterRefreshStream Error: $e');
      }
    );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
