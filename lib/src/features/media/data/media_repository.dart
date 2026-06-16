import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:file_picker/file_picker.dart';

import '../../media/domain/media_item.dart';
import 'supabase_media_repository.dart';
import '../../../utils/supabase_provider.dart';

abstract class MediaRepository {
  Future<List<MediaItem>> getMediaItems();
  Future<void> addMediaItem(MediaItem item);
  Future<String> uploadFile(PlatformFile file);
  Future<void> deleteMediaItem(String id);
  Stream<List<MediaItem>> watchMediaItems();
  Future<int> getTotalSizeBytes();
}

class MockMediaRepository implements MediaRepository {
  final List<MediaItem> _items = [
    MediaItem(
      id: '1',
      title: 'Volunteer Handbook 2024',
      type: MediaType.pdf,
      url: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf', // Valid dummy PDF
      authorName: 'Admin',
      uploadDate: DateTime.now().subtract(const Duration(days: 30)),
      fileSize: '4.2 MB',
    ),
    MediaItem(
      id: '2',
      title: 'Worship Set List - Sunday',
      type: MediaType.audio,
      url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3', // Valid dummy MP3
      authorName: 'Worship Leader',
      uploadDate: DateTime.now().subtract(const Duration(days: 2)),
      fileSize: '12 MB',
    ),
  ];

  @override
  Future<List<MediaItem>> getMediaItems() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _items;
  }

  @override
  Future<void> addMediaItem(MediaItem item) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _items.insert(0, item);
  }

  @override
  Future<String> uploadFile(PlatformFile file) async {
    // Simulate upload delay
    await Future.delayed(const Duration(seconds: 2));
    
    // In real implementation:
    // 1. Create MultipartRequest
    // 2. Add file.path or file.bytes
    // 3. Send to VPS endpoint
    // 4. Return URL from response
    
    return 'https://example.com/uploads/${file.name}';
  }

  @override
  Future<void> deleteMediaItem(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _items.removeWhere((i) => i.id == id);
  }

  @override
  Stream<List<MediaItem>> watchMediaItems() async* {
    yield _items;
  }

  @override
  Future<int> getTotalSizeBytes() async {
    return 100 * 1024 * 1024; // Mock 100 MB
  }
}

final mediaRepositoryProvider = Provider<MediaRepository>((ref) {
  return SupabaseMediaRepository(ref.watch(supabaseClientProvider), ref);
});

final mediaItemsProvider = StreamProvider.autoDispose<List<MediaItem>>((ref) {
  // Cache for 5 minutes to prevent reload on short navigation
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 5), () {
    link.close();
  });
  ref.onDispose(() => timer.cancel());

  final repository = ref.watch(mediaRepositoryProvider);
  return repository.watchMediaItems();
});
