import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../error_handling/data/error_logging_service.dart';
import '../../error_handling/domain/app_exception.dart';
import '../../services/domain/service_event.dart';
import '../../../utils/date_time_extensions.dart';
import 'services_repository.dart';
import '../../authentication/data/auth_repository.dart';

class SupabaseServicesRepository implements ServicesRepository {
  final SupabaseClient _supabase;
  final Ref _ref;

  SupabaseServicesRepository(this._supabase, this._ref);

  @override
  Future<List<ServiceEvent>> getUpcomingServices() async {
    try {
      // Fetch services starting from the beginning of today (IST)
      final nowIst = DateTime.now().toIst();
      final startOfDayIst = DateTime(nowIst.year, nowIst.month, nowIst.day);
      
      // Convert IST start of day to UTC for query comparison
      // We use .fromIstToUtc() because our timestamps in DB are stored as "IST input shifted to UTC"
      final startOfDayUtc = startOfDayIst.fromIstToUtc();

      final response = await _supabase
          .from('service_events')
          .select()
          .gte('service_date', startOfDayUtc.toIso8601String())
          .eq('is_active', true) // Filter active only
          .order('service_date', ascending: true);

      final data = response as List<dynamic>;
      return data.map((json) => _mapService(json)).toList();
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'getUpcomingServices');
      throw ErrorHandler.from(e);
    }
  }

  ServiceEvent _mapService(Map<String, dynamic> json) {
    // Standard IST: Read UTC from DB and convert to IST for display
    final utc = DateTime.parse(json['service_date']);
    return ServiceEvent(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      dateTime: utc.toIst(), // Convert UTC -> IST
      addedBy: json['added_by'],
    );
  }

  @override
  Future<void> createService(ServiceEvent service) async {
    try {
      // Standard IST: Take default input (assumed IST) and store as UTC
      // If the picker returns a specific DateTime, we ensure it's treated as IST
      final local = service.dateTime; 
      // Treat 'local' components as if they are IST, then convert to UTC
      final istToUtc = local.fromIstToUtc();

      await _supabase.from('service_events').insert({
        'id': service.id, 
        'title': service.title,
        'description': service.description,
        'service_date': istToUtc.toIso8601String(),
        'added_by': _ref.read(authRepositoryProvider).currentUser?.uid,
        'is_active': true, 
      });
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'createService');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Future<void> updateService(ServiceEvent service) async {
    try {
      // Standard IST: Treat input as IST -> UTC
      final local = service.dateTime;
      final istToUtc = local.fromIstToUtc();

      await _supabase.from('service_events').update({
        'title': service.title,
        'description': service.description,
        'service_date': istToUtc.toIso8601String(),
      }).eq('id', service.id);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'updateService');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Future<void> deleteService(String id) async {
    try {
      // Soft delete
      await _supabase.from('service_events').update({'is_active': false}).eq('id', id);
    } catch (e, stack) {
      _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'deleteService');
      throw ErrorHandler.from(e);
    }
  }

  @override
  Stream<List<ServiceEvent>> watchUpcomingServices() {
    return _supabase
        .from('service_events')
        .stream(primaryKey: ['id'])
        .eq('is_active', true) // Server-side filter for real-time updates
        .order('service_date', ascending: true)
        .map((data) {
           try {
              // Filter for services from start of today (IST) onwards
              final nowIst = DateTime.now().toIst();
              final startOfDayIst = DateTime(nowIst.year, nowIst.month, nowIst.day);
              
              return data
                  .map((json) => _mapService(json))
                  .where((s) => s.dateTime.isAfter(startOfDayIst) || s.dateTime.isAtSameMomentAs(startOfDayIst))
                  .toList();
           } catch (e, stack) {
              _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchUpcomingServices_map');
              throw ErrorHandler.from(e);
           }
        })
        .handleError((e, stack) {
           _ref.read(errorLoggingServiceProvider).logError(e, stack, context: 'watchUpcomingServices_stream');
           throw ErrorHandler.from(e);
        });
  }
}
