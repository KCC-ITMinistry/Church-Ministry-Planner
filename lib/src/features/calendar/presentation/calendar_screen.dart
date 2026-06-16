import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../authentication/data/auth_repository.dart';
import '../../services/domain/service_event.dart';
import '../../services/data/services_repository.dart';
import '../../scheduling/data/google_calendar_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _isSyncing = false;

  Future<void> _syncToGoogleCalendar(List<ServiceEvent> services) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user?.email == null || !user!.email!.toLowerCase().endsWith('@gmail.com')) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Google Calendar Sync'),
            content: Text('Verification failed. Use a Gmail account to sync with Google Calendar.\n\nCurrent Email: ${user?.email ?? "Unknown"}'),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
          ),
        );
      }
      return;
    }

    // Confirm Sync
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sync to Google Calendar'),
        content: Text('This will add ${services.length} upcoming events to your primary Google Calendar.\n\nContinue?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sync')),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isSyncing = true);
    try {
      final repo = ref.read(googleCalendarRepositoryProvider);
      
      int count = 0;
      for (final service in services) {
        // Default duration 2 hours
        final endTime = service.dateTime.add(const Duration(hours: 2));
        
        await repo.addEvent(
          title: service.title,
          description: service.description ?? 'Service at Church',
          startTime: service.dateTime,
          endTime: endTime,
          location: 'Church', 
        );
        count++;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Successfully added $count events to Google Calendar!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sync failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final upcomingServicesValue = ref.watch(upcomingServicesProvider);
    // Clamp text scale to prevent layout breakage on large fonts
    final clampedContext = MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling);

    return MediaQuery(
      data: clampedContext,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        body: Container(
          decoration: AppTheme.getBackgroundDecoration(context),
          child: upcomingServicesValue.when(
            data: (services) {
              final events = _groupServicesByDate(services);
              final selectedEvents = _getEventsForDay(events, _selectedDay ?? _focusedDay);
      
              return RefreshIndicator(
                onRefresh: () async {
                   return ref.refresh(upcomingServicesProvider.future);
                },
                color: AppTheme.primaryOrange,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverAppBar(
                    title: const Text('Calendar'),
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    pinned: true,
                    actions: [
                      IconButton(
                        icon: _isSyncing 
                          ? const SizedBox(
                              width: 20, 
                              height: 20, 
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                            ) 
                          : const Icon(Icons.sync),
                        tooltip: 'Sync to Google Calendar',
                        onPressed: _isSyncing ? null : () => _syncToGoogleCalendar(services),
                      ),
                    ],
                    flexibleSpace: Container(
                       decoration: AppTheme.getBackgroundDecoration(context),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: GlassContainer(
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.black 
                            : Colors.white,
                        opacity: 0.1,
                        child: TableCalendar<ServiceEvent>(
                          firstDay: DateTime.utc(2023, 1, 1),
                          lastDay: DateTime.utc(2030, 12, 31),
                          focusedDay: _focusedDay,
                          calendarFormat: _calendarFormat,
                          selectedDayPredicate: (day) {
                            return isSameDay(_selectedDay, day);
                          },
                          onDaySelected: (selectedDay, focusedDay) {
                            if (!isSameDay(_selectedDay, selectedDay)) {
                              setState(() {
                                _selectedDay = selectedDay;
                                _focusedDay = focusedDay;
                              });
                            }
                          },
                          onFormatChanged: (format) {
                            if (_calendarFormat != format) {
                              setState(() {
                                _calendarFormat = format;
                              });
                            }
                          },
                          onPageChanged: (focusedDay) {
                            _focusedDay = focusedDay;
                          },
                          eventLoader: (day) {
                            return _getEventsForDay(events, day);
                          },
                          calendarStyle: CalendarStyle(
                            markerDecoration: BoxDecoration(
                              color: Theme.of(context).primaryColor,
                              shape: BoxShape.circle,
                            ),
                            todayDecoration: BoxDecoration(
                              color: Theme.of(context).primaryColor.withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                            selectedDecoration: BoxDecoration(
                              color: Theme.of(context).primaryColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 8.0)),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final service = selectedEvents[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                          child: GlassContainer(
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? Colors.black 
                                : Colors.white,
                             opacity: 0.05,
                             onTap: () => context.push('/services/${service.id}'),
                            child: ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(DateFormat.jm().format(service.dateTime)),
                              ),
                              title: Text(service.title),
                              subtitle: Text(service.description ?? ''),
                            ),
                          ),
                        );
                      },
                      childCount: selectedEvents.length,
                    ),
                  ),
                  SliverSafeArea(
                    top: false,
                    bottom: true,
                    sliver: const SliverPadding(padding: EdgeInsets.only(bottom: 20)),
                  ),
                ],
              ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Center(child: Text('Error: $e')),
          ),
        ),
      ),
    );
  }

  Map<DateTime, List<ServiceEvent>> _groupServicesByDate(List<ServiceEvent> services) {
    final Map<DateTime, List<ServiceEvent>> data = {};
    for (var service in services) {
      final date = DateTime.utc(
        service.dateTime.year,
        service.dateTime.month,
        service.dateTime.day,
      );
      if (data[date] == null) data[date] = [];
      data[date]!.add(service);
    }
    return data;
  }

  List<ServiceEvent> _getEventsForDay(Map<DateTime, List<ServiceEvent>> events, DateTime day) {
    return events[DateTime.utc(day.year, day.month, day.day)] ?? [];
  }
}
