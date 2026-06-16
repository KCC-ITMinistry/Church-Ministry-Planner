import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/scheduling_repository.dart';
import '../../domain/schedule_assignment.dart';
import '../../../authentication/data/auth_repository.dart';
import '../../../../common_widgets/glass_container.dart';
import '../../../../theme/app_theme.dart';

class ScheduleRequestsWidget extends ConsumerWidget {
  const ScheduleRequestsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authRepositoryProvider).currentUser;
    if (user == null) return const SizedBox.shrink();

    final assignmentsValue = ref.watch(userAssignmentsProvider(user.uid));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My Schedule',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
        ),
          const SizedBox(height: 12),
        assignmentsValue.when(
          data: (assignments) {
            // Sort assignments: pending first, then by service date or id
            assignments.sort((a, b) {
              if (a.status == AssignmentStatus.pending && b.status != AssignmentStatus.pending) return -1;
              if (a.status != AssignmentStatus.pending && b.status == AssignmentStatus.pending) return 1;
              return 0; 
            });

            if (assignments.isEmpty) {
              return GlassContainer(
                opacity: 0.1,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Center(
                    child: Text('No pending requests', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: assignments.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final assignment = assignments[index];
                return _buildRequestCard(context, ref, assignment);
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Text('Error: $e', style: const TextStyle(color: AppTheme.errorRed)),
        ),
      ],
    );
  }

  Widget _buildRequestCard(BuildContext context, WidgetRef ref, ScheduleAssignment assignment) {
    return GlassContainer(
      opacity: 0.1,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event, color: AppTheme.primaryOrange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Service Request', 
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            assignment.serviceTitle,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          if (assignment.serviceDateTime != null)
             Text(
              DateFormat('MMM d, y • h:mm a').format(assignment.serviceDateTime!),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 13),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'Role: ${assignment.role}',
              style: const TextStyle(color: AppTheme.primaryOrange, fontWeight: FontWeight.w500),
            ),
          ),
          if (assignment.status == AssignmentStatus.pending) ...[
            const SizedBox(height: 12),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                       try {
                         await ref.read(schedulingRepositoryProvider).respondToAssignment(assignment.id, AssignmentStatus.declined);
                         // Refresh
                         ref.invalidate(userAssignmentsProvider(ref.read(authRepositoryProvider).currentUser!.uid));
                       } catch (e) {
                         if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                         }
                       }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.errorRed,
                      side: const BorderSide(color: AppTheme.errorRed),
                      padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12), // Compact
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                       try {
                         await ref.read(schedulingRepositoryProvider).respondToAssignment(assignment.id, AssignmentStatus.confirmed);
                         // Refresh
                         ref.invalidate(userAssignmentsProvider(ref.read(authRepositoryProvider).currentUser!.uid));
                       } catch (e) {
                         if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                         }
                       }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentGreen,
                      foregroundColor: AppTheme.white,
                      padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }



  String _getStatusText(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.pending:
        return 'Pending Approval';
      case AssignmentStatus.confirmed:
        return 'Accepted';
      case AssignmentStatus.declined:
        return 'Declined';
    }
  }

  Color _getStatusColor(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.pending:
        return AppTheme.primaryOrange;
      case AssignmentStatus.confirmed:
        return AppTheme.accentGreen;
      case AssignmentStatus.declined:
        return AppTheme.errorRed;
    }
  }
}
