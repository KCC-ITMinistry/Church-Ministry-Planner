import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../data/settings_repository.dart';

class ManagedAppContentScreen extends ConsumerStatefulWidget {
  const ManagedAppContentScreen({super.key});

  @override
  ConsumerState<ManagedAppContentScreen> createState() => _ManagedAppContentScreenState();
}

class _ManagedAppContentScreenState extends ConsumerState<ManagedAppContentScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _privacyController = TextEditingController();
  final _aboutController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    // Fetch directly from repository to ensure fresh data
    try {
      final repo = ref.read(settingsRepositoryProvider);
      final privacy = await repo.getPrivacyPolicy();
      final about = await repo.getAboutUs();
      
      if (mounted) {
        _privacyController.text = privacy;
        _aboutController.text = about;
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveContent(String key) async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      if (key == 'privacy') {
        await repo.updatePrivacyPolicy(_privacyController.text);
        ref.invalidate(privacyPolicyProvider); // Refresh the global provider
      } else {
        await repo.updateAboutUs(_aboutController.text);
        ref.invalidate(aboutUsProvider); // Refresh the global provider
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Content updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString();
        // If it's an AppException, try to show more info if it's "Unexpected"
        if (e.toString().contains('unexpected error')) {
           // We can't easily cast to AppException here without importing it or checking type
           // But since settings repo throws it, it probably is one.
           // Let's just catch e as dynamic and print more.
           errorMsg += '\nDetails: $e'; 
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Error: $errorMsg')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _privacyController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(), // Good for refresh if needed later
          slivers: [
            SliverAppBar(
              title: Text('App Content Management', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
              pinned: true,
            ),
            SliverFillRemaining(
              hasScrollBody: true,
              child: NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicatorColor: AppTheme.primaryOrange,
                          labelColor: AppTheme.primaryOrange,
                          unselectedLabelColor: Theme.of(context).colorScheme.onSurface,
                          tabs: const [
                             Tab(text: 'Privacy Policy'),
                             Tab(text: 'About Us'),
                          ],
                        ),
                      ),
                    ),
                  ],
                  body: _isLoading 
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildEditor(context, 'privacy', _privacyController),
                          _buildEditor(context, 'about', _aboutController),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditor(BuildContext context, String key, TextEditingController controller) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GlassContainer(
            opacity: 0.05,
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: controller,
              maxLines: 20,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Enter content here...',
                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Save Changes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: AppTheme.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () => _saveContent(key),
            ),
          ),
          // Add extra padding at bottom for safe area
           SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
        ],
      ),
    );
  }
}
