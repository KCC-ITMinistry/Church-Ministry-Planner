import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../analytics/data/analytics_repository.dart';
import '../../../common_widgets/error_message_widget.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

class AnalyticsDashboardScreen extends ConsumerWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsValue = ref.watch(analyticsStatsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true, 
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: statsValue.when(
          data: (stats) {
            final allMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
            // Calculate dynamic maxY
            final maxCount = stats.servicesPerMonth.values.fold(0, (prev, curr) => curr > prev ? curr : prev);
            final maxY = (maxCount > 10 ? maxCount + 2 : 10).toDouble();

            return RefreshIndicator(
              onRefresh: () async {
                return ref.refresh(analyticsStatsProvider.future);
              },
              color: AppTheme.primaryOrange,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                SliverAppBar(
                  title: Text('Analytics', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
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
                    delegate: SliverChildListDelegate([
                      _buildSummaryCards(context, stats),
                      const SizedBox(height: 24),
                      Text('Monthly Services', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: maxY,
                            titlesData: FlTitlesData(
                              show: true,
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    if (value.toInt() >= 0 && value.toInt() < allMonths.length) {
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          allMonths[value.toInt()], 
                                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 10)
                                        ),
                                      );
                                    }
                                    return const Text('');
                                  },
                                ),
                              ),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: allMonths.asMap().entries.map((entry) {
                               final index = entry.key;
                               final monthName = entry.value;
                               final count = stats.servicesPerMonth[monthName] ?? 0;
                               
                               return BarChartGroupData(
                                 x: index,
                                 barRods: [
                                   BarChartRodData(
                                     toY: count.toDouble(), 
                                     color: AppTheme.primaryOrange, 
                                     width: 12, // Slightly thinner to fit 12 bars
                                     borderRadius: const BorderRadius.vertical(top: Radius.circular(4))
                                   )
                                 ],
                               );
                            }).toList(),
                            gridData: FlGridData(show: false),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text('Top Servers (Graph)', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sections: stats.topServers.take(4).map((volunteer) {
                              return PieChartSectionData(
                                value: volunteer.serviceCount.toDouble(),
                                title: '${volunteer.serviceCount}',
                                titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), // Keep white for contrast on colored slices
                                radius: 50,
                                showTitle: true,
                                color: Colors.primaries[stats.topServers.indexOf(volunteer) % Colors.primaries.length],
                              );
                            }).toList(),
                            sectionsSpace: 2,
                            centerSpaceRadius: 40,
                          ),
                        ),
                      ),
                      // Legend
                      const SizedBox(height: 16),
                      ...stats.topServers.take(4).map((v) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 16, height: 16,
                          decoration: BoxDecoration(
                            color: Colors.primaries[stats.topServers.indexOf(v) % Colors.primaries.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        title: Text(v.volunteerName, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                        trailing: Text('${v.serviceCount} services', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                      )),
                      // Add bottom padding
                      SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
                    ]),
                  ),
                ),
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

  Widget _buildSummaryCards(BuildContext context, dynamic stats) {
    return Row(
      children: [
        Expanded(
          child: GlassContainer(
            opacity: 0.1,
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text('${stats.totalServices}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppTheme.primaryOrange, fontWeight: FontWeight.bold)),
                Text('Total Services', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: GlassContainer(
            opacity: 0.1,
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text('${stats.totalVolunteers}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppTheme.primaryOrange, fontWeight: FontWeight.bold)),
                Text('Active Volunteers', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
