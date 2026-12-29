import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/statistics_controller.dart';

/// Dashboard screen displaying reading statistics.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(statisticsControllerProvider);
    final controller = ref.read(statisticsControllerProvider.notifier);
    final stats = controller.getOverallStats();

    return Scaffold(
      appBar: AppBar(title: const Text('Reading Statistics')),
      body: sessions.isEmpty
          ? _buildEmptyState(context)
          : _buildStatisticsDashboard(context, stats, controller),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart, size: 64, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            'No reading data yet',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            'Start reading to see your statistics here',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsDashboard(
    BuildContext context,
    ReadingStatistics stats,
    StatisticsController controller,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildStatCard(
          context,
          icon: Icons.access_time,
          title: 'Total Reading Time',
          value: _formatDuration(stats.totalReadingTimeMinutes),
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        _buildStatCard(
          context,
          icon: Icons.text_fields,
          title: 'Words Presented',
          value: _formatNumber(stats.totalWordsPresented),
          color: Theme.of(context).colorScheme.secondary,
        ),
        const SizedBox(height: 16),
        _buildStatCard(
          context,
          icon: Icons.speed,
          title: 'Average Speed',
          value: '${stats.averageWpm.toStringAsFixed(0)} WPM',
          color: Theme.of(context).colorScheme.tertiary,
        ),
        const SizedBox(height: 16),
        _buildStatCard(
          context,
          icon: Icons.play_circle_outline,
          title: 'Reading Sessions',
          value: stats.totalSessions.toString(),
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 32),
        Text('Recent Sessions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        ...controller
            .getRecentSessions(limit: 5)
            .map((session) => _buildSessionCard(context, session)),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(BuildContext context, ReadingSession session) {
    final duration = session.duration;
    final durationText = '${duration.inMinutes}m ${duration.inSeconds % 60}s';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(Icons.history, color: Theme.of(context).colorScheme.onSurfaceVariant),
        title: Text('Book: ${session.bookId}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_formatNumber(session.wordsPresented)} words • $durationText',
            ),
            Text(
              _formatTimestamp(session.endTime),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        trailing: Text(
          '${session.averageWpm.toStringAsFixed(0)} WPM',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String _formatDuration(double minutes) {
    if (minutes < 60) {
      return '${minutes.toStringAsFixed(0)} min';
    } else {
      final hours = (minutes / 60).floor();
      final remainingMinutes = (minutes % 60).round();
      return '${hours}h ${remainingMinutes}m';
    }
  }

  String _formatNumber(int number) {
    if (number < 1000) {
      return number.toString();
    } else if (number < 1000000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    } else {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays == 0) {
      return 'Today at ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}
