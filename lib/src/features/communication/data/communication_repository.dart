import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../communication/domain/announcement.dart';

import 'supabase_announcements_repository.dart';
import '../../../utils/supabase_provider.dart';

abstract class CommunicationRepository {
  Future<List<Announcement>> getAnnouncements();
  Future<void> addAnnouncement(Announcement announcement);
  Stream<List<Announcement>> watchAnnouncements();
  Future<void> updateAnnouncement(Announcement announcement);
  Future<void> deleteAnnouncement(String id);
}

class MockCommunicationRepository implements CommunicationRepository {
  final List<Announcement> _announcements = [
    Announcement(
      id: '1',
      title: 'Welcome to Church Ministry Planner',
      message: 'This is the new app for all ministry planning!',
      dateTime: DateTime.now().subtract(const Duration(days: 1)),
      authorName: 'Admin',
    ),
  ];

  @override
  Future<List<Announcement>> getAnnouncements() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _announcements;
  }

  @override
  Future<void> addAnnouncement(Announcement announcement) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _announcements.insert(0, announcement); // Add to top
  }

  @override
  Stream<List<Announcement>> watchAnnouncements() async* {
    yield _announcements;
    // In real app, this would be reactive
  }

  @override
  Future<void> updateAnnouncement(Announcement announcement) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _announcements.indexWhere((a) => a.id == announcement.id);
    if (index != -1) {
      _announcements[index] = announcement;
    }
  }

  @override
  Future<void> deleteAnnouncement(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _announcements.removeWhere((a) => a.id == id);
  }
}



final communicationRepositoryProvider = Provider<CommunicationRepository>((ref) {
  return SupabaseCommunicationRepository(ref.watch(supabaseClientProvider), ref);
});

final announcementsProvider = StreamProvider.autoDispose<List<Announcement>>((ref) {
  // Cache for 5 minutes to prevent reload on short navigation
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 5), () {
    link.close();
  });
  ref.onDispose(() => timer.cancel());

  final repository = ref.watch(communicationRepositoryProvider);
  return repository.watchAnnouncements().distinct((a, b) => const ListEquality().equals(a, b));
});
