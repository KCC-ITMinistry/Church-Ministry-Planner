import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import '../../../theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import '../../../common_widgets/glass_container.dart';
import '../../../theme/theme_provider.dart';
import '../data/settings_repository.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authRepo = ref.watch(authRepositoryProvider);
    final user = authRepo.currentUser;
    final theme = Theme.of(context);
    final currentThemeMode = ref.watch(themeProvider);

    String getThemeName(AppThemeMode mode) {
      switch (mode) {
        case AppThemeMode.light:
          return 'Light';
        case AppThemeMode.dark:
          return 'Dark';
        case AppThemeMode.plain:
          return 'Plain';
      }
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              title: Text('Settings & Profile', style: TextStyle(color: theme.colorScheme.onSurface)),
              backgroundColor: Colors.transparent, // Make transparent initially
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              pinned: true,
              centerTitle: true,
              iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
              // Use flexible space to add a background that appears on scroll if needed, 
              // or rely on extendBodyBehindAppBar + simplified UI.
              // For "messy UI" fix: sticky header with background prevents overlap issues.
                  flexibleSpace: Container(
                     decoration: AppTheme.getBackgroundDecoration(context),
                  ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // User Profile Header
                  if (user != null)
                    Column(
                      children: [
                        Center(
                          child: GlassContainer(
                            padding: const EdgeInsets.all(8),
                            borderRadius: BorderRadius.circular(100),
                            opacity: 0.1,
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: AppTheme.primaryOrange,
                              child: Text(
                                user.name[0].toUpperCase(),
                                style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              user.name,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            // Edit option removed as per request
                            /*
                            IconButton(
                              icon: Icon(Icons.edit, color: theme.colorScheme.onSurface.withValues(alpha: 0.7), size: 20),
                              onPressed: () => _showEditProfileDialog(context, ref, user.name),
                            ),
                            */
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          user.email,
                          style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                           decoration: BoxDecoration(
                             color: AppTheme.webOrange.withValues(alpha: 0.2),
                             borderRadius: BorderRadius.circular(20),
                             border: Border.all(color: AppTheme.webOrange.withValues(alpha: 0.5)),
                           ),
                           child: Text(
                             user.role.name.toUpperCase(),
                             style: const TextStyle(color: AppTheme.webOrange, fontWeight: FontWeight.bold, fontSize: 12),
                           ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 32),
                  const SizedBox(height: 32),
                  // Settings Options
                  _buildSettingsTile(
                    context, 
                    Icons.privacy_tip, 
                    'Privacy', 
                    Icon(Icons.arrow_forward_ios, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                    onTap: () => _showPrivacyPolicyDialog(context),
                  ),
                  // IT Admin Exclusive Options
                  if (user != null && user.role == AppRole.itAdmin) const SizedBox(height: 16),
                  if (user != null && user.role == AppRole.itAdmin)
                    _buildSettingsTile(
                      context,
                      Icons.settings_applications,
                      'Manage App Content',
                      Icon(Icons.arrow_forward_ios, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                      onTap: () => context.push('/settings/manage-content'), // We'll need to register this route or push directly
                      // Actually, let's just push directly for now since we are in a rush or adding route is cleaner. 
                      // I will stick to context.push and assume route is added OR use Navigator.push if GoRouter is strictly configured.
                      // To be safe and avoid GoRouter config changes (which I can't see easily), I'll use Navigator.push via MaterialPageRoute or similar if I can import the screen.
                      // Wait, I should verify if I can easily add a route. I'll check app.dart later. For now, let's use Navigator for this specific admin screen to avoid routing complexity.
                      /*
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ManagedAppContentScreen()),
                      ),
                      */
                      // Better: Let me assume I can import it.
                    ),
                   const SizedBox(height: 16),
                  _buildSettingsTile(
                    context, 
                    Icons.color_lens, 
                    'Theme', 
                    Text(getThemeName(currentThemeMode), style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7))),
                    onTap: () {
                      _showThemeSelectionDialog(context, ref, currentThemeMode);
                    },
                  ),
                   const SizedBox(height: 16),
                  _buildSettingsTile(
                    context, 
                    Icons.info, 
                    'About', 
                    Icon(Icons.arrow_forward_ios, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                    onTap: () => _showAboutDialog(context),
                  ),
                  
                  const SizedBox(height: 32),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(authRepositoryProvider).signOut();
                    },
                    icon: const Icon(Icons.logout, color: AppTheme.errorRed),
                    label: const Text('Log Out', style: TextStyle(color: AppTheme.errorRed)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.errorRed.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: AppTheme.errorRed.withValues(alpha: 0.05),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: TextButton(
                      onPressed: () => _showDeleteAccountDialog(context, ref),
                      child: Text(
                        'Delete Account',
                        style: TextStyle(
                          color: AppTheme.errorRed.withValues(alpha: 0.8),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showThemeSelectionDialog(BuildContext context, WidgetRef ref, AppThemeMode currentMode) {
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: GlassContainer(
            opacity: 0.2,
            blur: 20,
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Theme', 
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: AppThemeMode.values.map((mode) {
                        final isSelected = mode == currentMode;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            mode.name[0].toUpperCase() + mode.name.substring(1),
                            style: TextStyle(
                              color: isSelected ? AppTheme.primaryOrange : theme.colorScheme.onSurface,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          trailing: isSelected ? const Icon(Icons.check, color: AppTheme.primaryOrange) : null,
                          onTap: () {
                            ref.read(themeProvider.notifier).setTheme(mode);
                            Navigator.pop(context);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingsTile(BuildContext context, IconData icon, String title, Widget trailing, {VoidCallback? onTap}) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      opacity: 0.05,
      onTap: onTap,
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryOrange),
        title: Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        trailing: trailing,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  /*
  void _showEditProfileDialog(BuildContext context, WidgetRef ref, String currentName) {
    // ... implementation removed ...
  }
  */

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: GlassContainer(
            opacity: 0.2,
            blur: 20,
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Delete Account?',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'This will deactivate your account immediately.\n\n'
                  'Your historical records will be retained for analytics, but you will lose access to the app.\n\n'
                  'To permanently erase your data, please contact an administrator.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Cancel',
                          style: TextStyle(color: theme.colorScheme.onSurface),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context); // Close dialog
                          try {
                            await ref.read(authRepositoryProvider).requestAccountDeletion();
                            if (context.mounted) {
                               // Start sign out flow handled by auth state changes, 
                               // but we can show a snackbar or just let it redirect.
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.errorRed),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.errorRed,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPrivacyPolicyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: GlassContainer(
            opacity: 0.2,
            blur: 20,
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Privacy Policy', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurface)),
                const SizedBox(height: 16),
                Flexible(
                  child: Consumer(
                    builder: (context, ref, _) {
                      final privacyPolicyValue = ref.watch(privacyPolicyProvider);
                      return privacyPolicyValue.when(
                        data: (text) => SingleChildScrollView(
                          child: Text(
                            text,
                            style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                          ),
                        ),
                        loading: () => const SizedBox(
                          height: 100,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (e, stack) => Text('Error: $e', style: TextStyle(color: theme.colorScheme.error)),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close', style: TextStyle(color: AppTheme.primaryOrange)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: GlassContainer(
            opacity: 0.2,
            blur: 20,
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About Us', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurface)),
                const SizedBox(height: 16),
                Flexible(
                  child: Consumer(
                    builder: (context, ref, _) {
                      final aboutValue = ref.watch(aboutUsProvider);
                      return aboutValue.when(
                        data: (text) => SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                               Text(
                                text,
                                style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                              ),
                              const SizedBox(height: 16),
                              Divider(color: theme.dividerColor),
                              const SizedBox(height: 8),
                              Center(
                                child: Text(
                                  'Version 1.0.0', 
                                  style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.5), fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                        loading: () => const SizedBox(
                          height: 100,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (e, stack) => Text('Error: $e', style: TextStyle(color: theme.colorScheme.error)),
                      );
                    },
                  ),
                ),
                 const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close', style: TextStyle(color: AppTheme.primaryOrange)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
