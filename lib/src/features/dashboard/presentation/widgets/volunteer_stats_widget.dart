import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/data/services_repository.dart';
import '../../../scheduling/data/scheduling_repository.dart';
import '../../../scheduling/domain/schedule_assignment.dart';
import '../../../../common_widgets/glass_container.dart';
import '../../../../theme/app_theme.dart';

class VolunteerStatsWidget extends ConsumerWidget {
  const VolunteerStatsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesValue = ref.watch(upcomingServicesProvider);

    return servicesValue.when(
      data: (services) {
        if (services.isEmpty) return const SizedBox.shrink();
        final nextService = services.first;
        
        final assignmentsValue = ref.watch(serviceAssignmentsProvider(nextService.id));

        return GlassContainer(
          opacity: 0.1,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CheckIn Status',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.primaryOrange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              assignmentsValue.when(
                data: (assignments) {
                  final checkedInCount = assignments.where((a) => a.checkInTime != null).length;
                  final total = assignments.length;
                  final progress = total > 0 ? checkedInCount / total : 0.0;

                  return Column(
                    children: [
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 12,
                        borderRadius: BorderRadius.circular(6),
                        backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                        color: AppTheme.primaryOrange,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentGreen),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('$checkedInCount Checked In', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                          Text('$total Scheduled', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                        ],
                      ),
                      if (total == 0)
                         Padding(
                           padding: const EdgeInsets.only(top: 8.0),
                           child: Text('No volunteers scheduled yet.', style: TextStyle(fontStyle: FontStyle.italic, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5))),
                         ),
                    ],
                  );
                },
                loading: () => const LinearProgressIndicator(color: AppTheme.primaryOrange),
                error: (_, __) => const Text('Unable to load stats', style: TextStyle(color: AppTheme.errorRed)),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
