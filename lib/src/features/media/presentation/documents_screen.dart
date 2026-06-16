import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../media/domain/media_item.dart';
import '../../media/data/media_repository.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import '../../../common_widgets/empty_content.dart';
import '../../../common_widgets/error_message_widget.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import '../../../common_widgets/liquid_confirmation_dialog.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  MediaType? _selectedType;
  bool _isUploading = false;

  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch $url');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open file: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaItemsValue = ref.watch(mediaItemsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: mediaItemsValue.when(
          data: (items) {
             final filteredItems = _selectedType == null
                  ? items
                  : items.where((i) => i.type == _selectedType).toList();

             return RefreshIndicator(
               onRefresh: () async {
                  return ref.refresh(mediaItemsProvider.future);
               },
               color: AppTheme.primaryOrange,
               child: CustomScrollView(
                 physics: const AlwaysScrollableScrollPhysics(),
                 slivers: [
                   SliverAppBar(
                  title: Text('Documents & Media', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                  pinned: true,
                  flexibleSpace: Container(
                     decoration: AppTheme.getBackgroundDecoration(context),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 8),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              FilterChip(
                                label: const Text('All'),
                                selected: _selectedType == null,
                                onSelected: (selected) {
                                  setState(() => _selectedType = null);
                                },
                                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                selectedColor: AppTheme.primaryOrange,
                                labelStyle: TextStyle(color: _selectedType == null ? AppTheme.black : Theme.of(context).colorScheme.onSurface),
                                checkmarkColor: AppTheme.black,
                              ),
                              const SizedBox(width: 8),
                              FilterChip(
                                label: const Text('PDF'),
                                selected: _selectedType == MediaType.pdf,
                                onSelected: (selected) {
                                  setState(() => _selectedType = selected ? MediaType.pdf : null);
                                },
                                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                selectedColor: AppTheme.primaryOrange,
                                labelStyle: TextStyle(color: _selectedType == MediaType.pdf ? AppTheme.black : Theme.of(context).colorScheme.onSurface),
                                checkmarkColor: AppTheme.black,
                              ),
                              const SizedBox(width: 8),
                              FilterChip(
                                label: const Text('Audio'),
                                selected: _selectedType == MediaType.audio,
                                onSelected: (selected) {
                                  setState(() => _selectedType = selected ? MediaType.audio : null);
                                },
                                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                selectedColor: AppTheme.primaryOrange,
                                labelStyle: TextStyle(color: _selectedType == MediaType.audio ? AppTheme.black : Theme.of(context).colorScheme.onSurface),
                                checkmarkColor: AppTheme.black,
                              ),
                              const SizedBox(width: 8),
                                FilterChip(
                                label: const Text('Image'),
                                selected: _selectedType == MediaType.image,
                                onSelected: (selected) {
                                  setState(() => _selectedType = selected ? MediaType.image : null);
                                },
                                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                selectedColor: AppTheme.primaryOrange,
                                labelStyle: TextStyle(color: _selectedType == MediaType.image ? AppTheme.black : Theme.of(context).colorScheme.onSurface),
                                checkmarkColor: AppTheme.black,
                              ),
                              const SizedBox(width: 8),
                              FilterChip(
                                label: const Text('Other'),
                                selected: _selectedType == MediaType.other,
                                onSelected: (selected) {
                                  setState(() => _selectedType = selected ? MediaType.other : null);
                                },
                                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                selectedColor: AppTheme.primaryOrange,
                                labelStyle: TextStyle(color: _selectedType == MediaType.other ? AppTheme.black : Theme.of(context).colorScheme.onSurface),
                                checkmarkColor: AppTheme.black,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
                      if (_isUploading) const LinearProgressIndicator(color: AppTheme.primaryOrange, backgroundColor: Colors.transparent),
                    ],
                  ),
                ),
                if (filteredItems.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: EmptyContent(
                        title: 'No Documents',
                        message: _selectedType != null 
                            ? 'No ${_selectedType!.name.toUpperCase()} files found.' 
                            : 'Upload files to share with your team.',
                        icon: Icons.folder_open,
                        onPressed: _shouldShowFab(ref) ? () => _showUploadDialog(context) : null,
                        actionLabel: _shouldShowFab(ref) ? 'Upload File' : null,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = filteredItems[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GlassContainer(
                              opacity: 0.1,
                              padding: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          _getIconForType(item.type),
                                          color: Theme.of(context).colorScheme.onSurface,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                            color: Theme.of(context).colorScheme.onSurface,
                                          ),
                                          softWrap: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Padding(
                                    padding: const EdgeInsets.only(left: 40),
                                    child: Text(
                                      '${item.authorName} • ${DateFormat.yMMMd().format(item.uploadDate)}',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                                            fontSize: 14,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(left: 40),
                                        child: item.fileSize != null
                                            ? Text(
                                                item.fileSize!,
                                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                                                      fontSize: 14,
                                                    ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: Icon(Icons.download, color: Theme.of(context).colorScheme.onSurface),
                                            onPressed: () => _launchURL(item.url),
                                            tooltip: 'Download',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                          ),
                                          if (_shouldShowFab(ref)) ...[
                                            const SizedBox(width: 16),
                                            IconButton(
                                              icon: const Icon(Icons.delete, color: AppTheme.errorRed),
                                              tooltip: 'Delete',
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () async {
                                                await LiquidConfirmationDialog.show(
                                                  context,
                                                  title: 'Delete Document?',
                                                  content: 'This action cannot be undone.',
                                                  confirmText: 'Delete',
                                                  isDestructive: true,
                                                  onConfirm: () async {
                                                    await ref.read(mediaRepositoryProvider).deleteMediaItem(item.id);
                                                    ref.invalidate(mediaItemsProvider);
                                                  },
                                                );
                                              },
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            ),
                          );
                        },
                        childCount: filteredItems.length,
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
             onRetry: () => ref.refresh(mediaItemsProvider),
          ),
        ),
      ),
      floatingActionButton: _shouldShowFab(ref)
          ? FloatingActionButton(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: AppTheme.black,
              onPressed: () => _showUploadDialog(context),
              child: const Icon(Icons.upload_file),
            )
          : null,
    );
  }
  
  bool _shouldShowFab(WidgetRef ref) {
    final userAsync = ref.watch(authStateChangesProvider);
    final user = userAsync.asData?.value;
    
    // Hide until loaded to prevent flicker
    if (user == null) return false;
    
    // IT Admin cannot add new entries
    if (user.role == AppRole.itAdmin) return false;
    
    // Volunteers cannot add resources
    if (user.role == AppRole.volunteer) return false;

    return true;
  }

  IconData _getIconForType(MediaType type) {
    switch (type) {
      case MediaType.pdf:
        return Icons.picture_as_pdf;
      case MediaType.audio:
        return Icons.audiotrack;
      case MediaType.image:
        return Icons.image;
      case MediaType.link:
        return Icons.link;
      case MediaType.other:
      default:
        return Icons.insert_drive_file;
    }
  }

  Future<void> _showUploadDialog(BuildContext context) async {
    final titleController = TextEditingController();
    MediaType selectedType = MediaType.pdf;
    PlatformFile? pickedFile;
    
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: GlassContainer(
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Upload Document', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 24),
                
                TextField(
                  controller: titleController,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  decoration: InputDecoration(
                    labelText: 'File Title', 
                    labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2))),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<MediaType>(
                  value: selectedType,
                  dropdownColor: Theme.of(context).cardColor,
                  decoration: InputDecoration(
                    labelText: 'File Type',
                    labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2))),
                  ),
                  items: MediaType.values.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(type.name.toUpperCase(), style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedType = val);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryOrange, 
                      side: const BorderSide(color: AppTheme.primaryOrange),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      try {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'mp3', 'doc', 'docx'],
                          withData: true,
                        );
                        
                           if (result != null) {
                            final file = result.files.first;
                            
                             setDialogState(() {
                               pickedFile = file;
                              if (titleController.text.isEmpty) {
                                titleController.text = file.name;
                              }
                              
                              // Auto-detect type
                              final ext = file.extension?.toLowerCase();
                              if (ext != null) {
                                if (['jpg', 'jpeg', 'png', 'gif'].contains(ext)) {
                                  selectedType = MediaType.image;
                                } else if (['mp3', 'wav', 'aac', 'm4a'].contains(ext)) {
                                  selectedType = MediaType.audio;
                                } else if (['pdf'].contains(ext)) {
                                  selectedType = MediaType.pdf;
                                } else {
                                  selectedType = MediaType.other;
                                }
                              }
                            });
                        }
                      } catch (e) {
                         // ignore
                      }
                    },
                    icon: const Icon(Icons.attach_file),
                    label: Text(pickedFile != null ? 'Selected: ${pickedFile!.name}' : 'Select File'),
                  ),
                ),
                
                const SizedBox(height: 32),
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
                      onPressed: pickedFile == null ? null : () async {
                        if (titleController.text.isNotEmpty && pickedFile != null) {
                          final fileSize = pickedFile!.size;
                          
                          // 1. File Size Limit (50 MB)
                          if (fileSize > 50 * 1024 * 1024) {
                             if (context.mounted) {
                               ScaffoldMessenger.of(context).showSnackBar(
                                 const SnackBar(content: Text('File too large. Max 50MB.')),
                               );
                             }
                             return;
                          }

                          // 2. Total Storage Limit (450 MB)
                          try {
                             final repo = ref.read(mediaRepositoryProvider);
                             final currentTotal = await repo.getTotalSizeBytes();
                             if (currentTotal + fileSize > 450 * 1024 * 1024) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Storage limit exceeded (Max 450MB). Delete old files first.')),
                                  );
                                }
                                return;
                             }
                          } catch (e) {
                             // Proceed if check fails? Better safe than sorry, but maybe just log it.
                             print('Error checking total size: $e');
                          }

                          Navigator.pop(context); // Close dialog first
                          
                          setState(() => _isUploading = true);
                          try {
                            // Upload logic
                            final currentUser = ref.read(authRepositoryProvider).currentUser;
                            final url = await ref.read(mediaRepositoryProvider).uploadFile(pickedFile!);
                            
                            final newItem = MediaItem(
                              id: const Uuid().v4(),
                              title: titleController.text,
                              type: selectedType,
                              url: url,
                              authorName: currentUser?.name ?? 'Admin',
                              uploadDate: DateTime.now(),
                              fileSize: '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB',
                            );
        
                            await ref.read(mediaRepositoryProvider).addMediaItem(newItem);
                            ref.invalidate(mediaItemsProvider);
                            
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Upload successful!')),
                              );
                            }
                          } catch (e) {
                             if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Upload failed: $e')),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isUploading = false);
                          }
                        }
                      },
                      child: const Text('Upload'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
