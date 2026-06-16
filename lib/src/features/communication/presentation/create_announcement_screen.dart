import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../communication/domain/announcement.dart';
import '../../communication/data/communication_repository.dart';
import '../../authentication/data/auth_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

class CreateAnnouncementScreen extends ConsumerStatefulWidget {
  final Announcement? announcementToEdit;
  const CreateAnnouncementScreen({super.key, this.announcementToEdit});

  @override
  ConsumerState<CreateAnnouncementScreen> createState() => _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends ConsumerState<CreateAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.announcementToEdit != null) {
      _titleController.text = widget.announcementToEdit!.title;
      _messageController.text = widget.announcementToEdit!.message;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final currentUser = ref.read(authRepositoryProvider).currentUser;
      
      // User requested that "Edit" actually creates a NEW announcement to trigger push notifications.
      // So we always generate a new ID and use current time.
      final newAnnouncement = Announcement(
        id: const Uuid().v4(), // Always new ID
        title: _titleController.text,
        message: _messageController.text,
        dateTime: DateTime.now(), // Always fresh time
        authorName: currentUser?.name ?? 'Admin',
        authorId: currentUser?.uid,
      );

      final router = GoRouter.of(context);
      
      try {
        await ref.read(communicationRepositoryProvider).addAnnouncement(newAnnouncement);
        
        ref.invalidate(announcementsProvider);
        
        if (mounted) {
          router.pop();
          ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Announcement posted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.errorRed),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, 
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              title: Text(widget.announcementToEdit != null ? 'Edit Announcement' : 'New Announcement', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
              centerTitle: true,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              pinned: true,
              iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
              flexibleSpace: Container(
                 decoration: AppTheme.getBackgroundDecoration(context),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: GlassContainer(
                  opacity: 0.1,
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _titleController,
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                          decoration: InputDecoration(
                            labelText: 'Title',
                            labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(color: AppTheme.primaryOrange),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          validator: (value) =>
                              (value == null || value.isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _messageController,
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                          decoration: InputDecoration(
                            labelText: 'Message',
                            labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(color: AppTheme.primaryOrange),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          maxLines: 5,
                          validator: (value) =>
                              (value == null || value.isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _submit,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: AppTheme.primaryOrange,
                              foregroundColor: AppTheme.black,
                            ),
                            child: Text(widget.announcementToEdit != null ? 'Post as New Announcement' : 'Post Announcement'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
             SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 20)),
          ],
        ),
      ),
    );
  }
}
