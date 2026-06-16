import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../services/domain/service_event.dart';
import '../../../services/data/services_repository.dart';
import '../../../../common_widgets/glass_container.dart';
import '../../../../theme/app_theme.dart';

class NextServiceWidget extends ConsumerStatefulWidget {
  const NextServiceWidget({super.key});

  @override
  ConsumerState<NextServiceWidget> createState() => _NextServiceWidgetState();
}

class _NextServiceWidgetState extends ConsumerState<NextServiceWidget> {
  // Timer to refresh the UI every minute so the "current" service updates automatically
  // as time passes (e.g., crossing the 2-hour mark or 15-min pre-start mark)
  // We don't need a Timer object here because we can just trigger a rebuild or rely on
  // the widget rebuilding when the stream updates. 
  // However, since the stream might not emit new values just because time passed,
  // we use a localized timer to call setState.
  
  @override
  void initState() {
    super.initState();
    // Rebuild every minute to check time conditions
    Stream.periodic(const Duration(minutes: 1)).listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    // Repository now returns everything from Start of Today.
    // We must filter/select the *correct* one to show as "Next/Current".
    final servicesValue = ref.watch(upcomingServicesProvider);

    return GlassContainer(
      opacity: 0.1,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Next Service',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Icon(Icons.event, color: Theme.of(context).primaryColor),
            ],
          ),
          const SizedBox(height: 12),
          servicesValue.when(
            data: (services) {
              final now = DateTime.now();
              ServiceEvent? displayService;
              List<ServiceEvent> futureServices = [];
              
              if (services.isEmpty) {
                // No services at all today or in future
                displayService = null;
              } else {
                 // 1. Filter out services that definitively ended yesterday (already done by repo, but safe to check)
                 // Repo returns from start of today.
                 
                 // 2. Logic to pick "Primary" service to show
                 // We iterate through services. The first one that satisfies the "show condition" wins.
                 
                 /*
                    Logic:
                    Iterate through sorted services (S1, S2, ...).
                    
                    For a service S_i:
                    - If S_i starts in the future:
                         Show it. (It's the next upcoming one).
                    - If S_i has started (Start <= Now):
                         Check if we should *still* show it or switch to S_{i+1}.
                         
                         Rule:
                         "Switch to Next Service automatically 15 mins before scheduled time (of Next Service)
                          if duration between the Next (current) and Upcoming service is less than 2 hours.
                          If duration is more than two hours, change after 2 hours from the time Current service started."
                          
                          Let Current = S_i
                          Let Upcoming = S_{i+1}
                          
                          Condition to KEEP showing S_i (Current):
                          
                          If S_{i+1} exists:
                             Gap = S_{i+1}.start - S_i.start
                             If Gap < 2 hours:
                                Show S_i until (S_{i+1}.start - 15 mins)
                             Else (Gap >= 2 hours):
                                Show S_i until (S_i.start + 2 hours)
                          Else (No S_{i+1}, S_i is the last one):
                             Show S_i until (S_i.start + 2 hours) (Default "service duration")
                  */
                  
                  for (int i = 0; i < services.length; i++) {
                    final current = services[i];
                    final next = (i + 1 < services.length) ? services[i + 1] : null;
                    
                    bool shouldShowCurrent = false;
                    
                    if (current.dateTime.isAfter(now)) {
                       // Future service, definitely show it (unless we skipped it? No, first future one is "Next")
                       shouldShowCurrent = true;
                    } else {
                       // Started service. Check cutoff.
                       DateTime cutoffTime;
                       
                       if (next != null) {
                         final gap = next.dateTime.difference(current.dateTime);
                         if (gap < const Duration(hours: 2)) {
                           // Gap < 2h: Show until 15 mins before Next starts
                           cutoffTime = next.dateTime.subtract(const Duration(minutes: 15));
                         } else {
                           // Gap >= 2h: Show until 2h after Current starts
                           cutoffTime = current.dateTime.add(const Duration(hours: 2));
                         }
                       } else {
                         // Last service of the day: Show for 2 hours
                         cutoffTime = current.dateTime.add(const Duration(hours: 2));
                       }
                       
                       if (now.isBefore(cutoffTime)) {
                         shouldShowCurrent = true;
                       }
                    }
                    
                    if (shouldShowCurrent) {
                      displayService = current;
                      // Future services are everything after this index
                      if (i + 1 < services.length) {
                        futureServices = services.sublist(i + 1);
                      }
                      break; // Found our primary service
                    }
                  }
              }

              if (displayService == null) {
                // If we went through all and none matched (e.g. all finished long ago)
                // logic: show "No upcoming services" OR show the *first* of list if it's tomorrow?
                // The repo currently fetches 'start of today'.
                // If all today's services are done, filter 'futureServices' to find real future ones?
                
                // Fallback: If we have future services in the list that we skipped? 
                // The loop above breaks on the *first* one that should show. 
                // If we didn't break, it means all services failed the check (all are "old").
                // In that case, look for any service strictly in the future (though logic above says isAfter(now) -> true).
                // So if we are here, it means all services are in the past AND passed their cutoff.
                // Just show empty.
                 return Text('No upcoming services scheduled.', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)));
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayService!.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat.yMMMMEEEEd().add_jm().format(displayService.dateTime),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.push('/services/${displayService!.id}'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: AppTheme.black,
                      ),
                      child: const Text('View Plan'),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(color: AppTheme.primaryOrange),
              ),
            ),
            error: (e, st) => Text('Error: $e', style: const TextStyle(color: AppTheme.errorRed)),
          ),
          const SizedBox(height: 24),
          Divider(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
          const SizedBox(height: 16),
          Text(
            'Upcoming',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          // Show services from the 'futureServices' list calculated above
          servicesValue.when(
            data: (services) {
               // Re-run logic to get 'futureServices' list since we can't easily share variables across the .when branches 
               // without extracting the logic.
               // Better approach: Extract logic to method. But inline for now to minimize refactor risk.
               
                  final now = DateTime.now();
                  List<ServiceEvent> subsequentServices = [];
                  
                  if (services.isNotEmpty) {
                    for (int i = 0; i < services.length; i++) {
                      final current = services[i];
                      final next = (i + 1 < services.length) ? services[i + 1] : null;
                      bool shouldShowCurrent = false;

                      if (current.dateTime.isAfter(now)) {
                         shouldShowCurrent = true;
                      } else {
                         DateTime cutoffTime;
                         if (next != null) {
                           final gap = next.dateTime.difference(current.dateTime);
                           if (gap < const Duration(hours: 2)) {
                             cutoffTime = next.dateTime.subtract(const Duration(minutes: 15));
                           } else {
                             cutoffTime = current.dateTime.add(const Duration(hours: 2));
                           }
                         } else {
                           cutoffTime = current.dateTime.add(const Duration(hours: 2));
                         }
                         if (now.isBefore(cutoffTime)) {
                           shouldShowCurrent = true;
                         }
                      }
                      
                      if (shouldShowCurrent) {
                        // Found display service at index i.
                        // subsequent are from i+1
                         if (i + 1 < services.length) {
                           subsequentServices = services.sublist(i + 1).take(3).toList();
                         }
                        break; 
                      }
                    }
                  }

              if (subsequentServices.isEmpty) {
                return Text('No more upcoming services.', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3), fontStyle: FontStyle.italic));
              }
              return Column(
                children: subsequentServices.map((service) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryOrange.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.calendar_today,
                          color: AppTheme.primaryOrange,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('MMM d • h:mm a').format(service.dateTime),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              service.title, // Title instead of Location for now
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )).toList(),
              );
            },
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
    );
  }
}


