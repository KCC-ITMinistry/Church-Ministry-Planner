import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../analytics/data/analytics_repository.dart';
import '../../../common_widgets/error_message_widget.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

class RecognitionScreen extends ConsumerWidget {
  const RecognitionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsValue = ref.watch(analyticsStatsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,

      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: statsValue.when(
          data: (stats) {
            return RefreshIndicator(
              onRefresh: () async {
                return ref.refresh(analyticsStatsProvider.future);
              },
              color: AppTheme.primaryOrange,
              child: CustomScrollView(
                 physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                SliverAppBar(
                  title: Text('Hall of Fame', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                  centerTitle: true,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  pinned: true,
                  iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                  flexibleSpace: Container(
                     decoration: AppTheme.getBackgroundDecoration(context),
                  ),
                ),
                SliverPadding(
                   padding: const EdgeInsets.all(16.0),
                   sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final volunteer = stats.topServers[index];
                        final isTop3 = index < 3;
                        
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: GlassContainer(
                            opacity: 0.1,
                            padding: EdgeInsets.zero,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isTop3 ? AppTheme.primaryOrange.withValues(alpha: 0.2 * (4-index)) : Theme.of(context).colorScheme.surfaceContainerHighest,
                                child: Text('#${index + 1}', style: const TextStyle(color: AppTheme.black)),
                              ),
                              title: Text(
                                volunteer.volunteerName,
                                style: isTop3 
                                    ? TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Theme.of(context).colorScheme.onSurface)
                                    : TextStyle(color: Theme.of(context).colorScheme.onSurface),
                              ),
                              subtitle: Text('${volunteer.serviceCount} Services Served', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                              trailing: isTop3 ? const Icon(Icons.emoji_events, color: AppTheme.primaryOrange) : null,
                            ),
                          ),
                        );
                      },
                      childCount: stats.topServers.length,
                    ),
                  ),
                ),
                SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 20)),
              ],
            ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => ErrorMessageWidget(errorMessage: e.toString(), onRetry: () => ref.refresh(analyticsStatsProvider)),
        ),
      ),
    );
  }
}
