import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../error_handling/data/error_logging_service.dart';
import '../../error_handling/domain/app_exception.dart';
import '../../communication/domain/announcement.dart';
import '../../../utils/date_time_extensions.dart'; // Added
import 'communication_repository.dart';

class SupabaseCommunicationRepository implements CommunicationRepository {
  final SupabaseClient _supabase;
  final Ref _ref;

  SupabaseCommunicationRepository(this._supabase, this._ref);

  @override
  Future<List<Announcement>> getAnnouncements() async {
    try {
      final response = await _supabase
          .from('announcements')
          .select('*, profiles(name)') // Join author profile
          .eq('is_active', true) // Filter active only
          .order('created_at', ascending: false);

      final data = response as List<dynamic>;
      return data.map((json) => _mapAnnouncement(json)).toList();
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'getAnnouncements');
      throw ErrorHandler.from(e);
    }
  }

  Announcement _mapAnnouncement(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    return Announcement(
      id: json['id'],
      title: json['title'],
      message: json['message'],
      dateTime: DateTime.parse(json['created_at']).toIst(), // UTC -> IST
      authorName: profile?['name'] ?? 'Admin',
      authorId: json['author_id'], // Map author_id
    );
  }

  @override
  Future<void> addAnnouncement(Announcement announcement) async {
    // In hybrid mode, we must ensure the author exists in api.profiles.
    // The authorId comes from Firebase User ID.
    // Profile sync is handled by AuthRepository. We trust the profile exists.
    // Invalid authorId will likely cause FK error, which is correct.

    try {
      await _supabase.from('announcements').insert({
        'title': announcement.title,
        'message': announcement.message,
        'author_id': announcement.authorId, // Now using the passed ID
      });
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'addAnnouncement');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Stream<List<Announcement>> watchAnnouncements() {
    return _supabase
        .from('announcements')
        .stream(primaryKey: ['id'])
        .eq('is_active', true) // Server-side filter
        .order('created_at', ascending: false)
        .asyncMap<List<Announcement>>((data) async {
           try {
             // Fetch author names
             if (data.isEmpty) return <Announcement>[];
             
             final authorIds = data.map((e) => e['author_id']).where((e) => e != null).toSet().toList();
             
             final List<Map<String, dynamic>> authors;
             if (authorIds.isNotEmpty) {
               authors = await _supabase.from('profiles').select('id, name').filter('id', 'in', authorIds);
             } else {
               authors = [];
             }
             
             final map = {for (var p in authors) p['id']: p['name']};

             return data
                 .map((json) {
               return Announcement(
                 id: json['id'],
                 title: json['title'],
                 message: json['message'],
                 dateTime: DateTime.parse(json['created_at']).toIst(), // UTC -> IST
                 authorName: map[json['author_id']] ?? 'Unknown',
                 authorId: json['author_id'],
               );
             }).toList();
           } catch (e, stack) {
             _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchAnnouncements_map');
             throw ErrorHandler.from(e);
           }
        })
        .handleError((e, stack) {
           _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchAnnouncements_stream');
           throw ErrorHandler.from(e);
        });
  }
  @override
  Future<void> updateAnnouncement(Announcement announcement) async {
    try {
      await _supabase.from('announcements').update({
        'title': announcement.title,
        'message': announcement.message,
      }).eq('id', announcement.id);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'updateAnnouncement');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Future<void> deleteAnnouncement(String id) async {
    try {
      // Soft delete
      await _supabase.from('announcements').update({'is_active': false}).eq('id', id);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'deleteAnnouncement');
      throw ErrorHandler.from(e);
    }
  }
}
