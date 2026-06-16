import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../communication/data/communication_repository.dart';
import '../../../../common_widgets/glass_container.dart';
import '../../../../theme/app_theme.dart';

class RecentAnnouncementsWidget extends ConsumerWidget {
  const RecentAnnouncementsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcementsValue = ref.watch(announcementsProvider);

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
                'Latest Updates',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.primaryOrange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.push('/announcements');
                },
                child: Text('View All', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
              ),
            ],
          ),
          Divider(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
          announcementsValue.when(
            data: (announcements) {
              if (announcements.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text('No recent announcements.', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                );
              }
              
              // Show top 2
              final recent = announcements.take(2).toList();
              
              return Column(
                children: recent.map((a) => InkWell(
                  onTap: () => context.push('/announcements'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                         children: [
                           CircleAvatar(
                             radius: 16,
                             backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                             child: Icon(Icons.notifications, size: 16, color: Theme.of(context).colorScheme.onSurface),
                           ),
                           const SizedBox(width: 12),
                           Expanded(
                             child: Column(
                               crossAxisAlignment: CrossAxisAlignment.start,
                               children: [
                                 Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                                 Text(
                                   DateFormat.MMMd().format(a.dateTime), 
                                   style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12),
                                 ),
                               ],
                             ),
                           ),
                         ],
                    ),
                  ),
                )).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryOrange)),
            error: (e, st) => Text('Error: $e', style: const TextStyle(color: AppTheme.errorRed)),
          ),
        ],
      ),
    );
  }
}
