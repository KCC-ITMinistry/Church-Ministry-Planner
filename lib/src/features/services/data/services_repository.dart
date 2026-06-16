import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';

import '../../services/domain/service_event.dart';
import 'supabase_services_repository.dart';
import '../../../utils/supabase_provider.dart';

abstract class ServicesRepository {
  Future<List<ServiceEvent>> getUpcomingServices();
  Future<void> createService(ServiceEvent service);
  Future<void> updateService(ServiceEvent service);
  Future<void> deleteService(String id);
  Stream<List<ServiceEvent>> watchUpcomingServices();
}

class MockServicesRepository implements ServicesRepository {
  final List<ServiceEvent> _services = [];

  MockServicesRepository() {
    _generateDefaultServices();
  }

  void _generateDefaultServices() {
    final now = DateTime.now();
    // Find next Sunday
    int daysUntilSunday = DateTime.sunday - now.weekday;
    if (daysUntilSunday <= 0) daysUntilSunday += 7;
    
    DateTime nextSunday = now.add(Duration(days: daysUntilSunday));
    
    // Generate for next 4 weeks
    for (int i = 0; i < 4; i++) {
      final sunday = nextSunday.add(Duration(days: i * 7));
      
      // 9 AM Trichy
      _services.add(ServiceEvent(
        id: 'sunday_9am_$i',
        title: 'Sunday Service (Trichy)',
        dateTime: DateTime(sunday.year, sunday.month, sunday.day, 9, 0),
        description: 'Morning Service at Trichy Campus',
      ));

      // 11 AM Trichy
      _services.add(ServiceEvent(
        id: 'sunday_11am_$i',
        title: 'Sunday Service (Trichy)',
        dateTime: DateTime(sunday.year, sunday.month, sunday.day, 11, 0),
        description: 'Second Morning Service at Trichy Campus',
      ));

      // 6 PM Madurai
      _services.add(ServiceEvent(
        id: 'sunday_6pm_$i',
        title: 'Sunday Service (Madurai)',
        dateTime: DateTime(sunday.year, sunday.month, sunday.day, 18, 0),
        description: 'Evening Service at Madurai Campus',
      ));
    }
  }

  @override
  Future<List<ServiceEvent>> getUpcomingServices() async {
    await Future.delayed(const Duration(milliseconds: 500));
    // Sort by date
    _services.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return _services;
  }

  @override
  Future<void> createService(ServiceEvent service) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _services.add(service);
  }

  @override
  Future<void> updateService(ServiceEvent service) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _services.indexWhere((s) => s.id == service.id);
    if (index != -1) {
      _services[index] = service;
    }
  }

  @override
  Future<void> deleteService(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _services.removeWhere((s) => s.id == id);
  }
  
  @override
  Stream<List<ServiceEvent>> watchUpcomingServices() async* {
    yield await getUpcomingServices();
  }
}



final servicesRepositoryProvider = Provider<ServicesRepository>((ref) {
  return SupabaseServicesRepository(ref.watch(supabaseClientProvider), ref);
});

final upcomingServicesProvider = StreamProvider.autoDispose<List<ServiceEvent>>((ref) {
  // Cache for 5 minutes to prevent reload on short navigation
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 5), () {
    link.close();
  });
  ref.onDispose(() => timer.cancel());

  final repository = ref.watch(servicesRepositoryProvider);
  return repository.watchUpcomingServices().distinct((a, b) => const ListEquality().equals(a, b));
});
