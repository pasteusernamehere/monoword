import 'package:material_ui/material_ui.dart';

/// Playback controls for the RSVP reader.
/// 
/// Provides play/pause button, WPM (words per minute) slider, and navigation controls.
class PlaybackControls extends StatelessWidget {
  const PlaybackControls({
    super.key,
    required this.isPlaying,
    required this.onPlayPause,
    required this.wpm,
    required this.onWpmChanged,
    this.onNextWord,
    this.onPreviousWord,
    this.onRestart,
    this.minWpm = 100,
    this.maxWpm = 1000,
  });

  /// Whether playback is currently active
  final bool isPlaying;

  /// Callback when play/pause button is tapped
  final VoidCallback onPlayPause;

  /// Current words per minute
  final int wpm;

  /// Callback when WPM slider value changes
  final ValueChanged<double> onWpmChanged;

  /// Callback for next word navigation (optional)
  final VoidCallback? onNextWord;

  /// Callback for previous word navigation (optional)
  final VoidCallback? onPreviousWord;

  /// Callback for restart (optional)
  final VoidCallback? onRestart;

  /// Minimum WPM (default: 100)
  final int minWpm;

  /// Maximum WPM (default: 1000)
  final int maxWpm;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // WPM slider
          Row(
            children: [
              const Icon(Icons.speed, size: 20),
              const SizedBox(width: 8),
              Text('$wpm WPM', style: Theme.of(context).textTheme.bodyMedium),
              Expanded(
                child: Slider(
                  value: wpm.toDouble(),
                  min: minWpm.toDouble(),
                  max: maxWpm.toDouble(),
                  divisions: (maxWpm - minWpm) ~/ 50,
                  label: '$wpm',
                  onChanged: onWpmChanged,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 8),
          
          // Navigation and play/pause controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Previous word button
              if (onPreviousWord != null)
                IconButton(
                  iconSize: 32,
                  onPressed: onPreviousWord,
                  icon: const Icon(Icons.skip_previous),
                  tooltip: 'Previous word',
                ),
              
              const SizedBox(width: 16),
              
              // Restart button
              if (onRestart != null)
                IconButton(
                  iconSize: 32,
                  onPressed: onRestart,
                  icon: const Icon(Icons.replay),
                  tooltip: 'Restart',
                ),
              
              const SizedBox(width: 16),
              
              // Play/pause button (centered and prominent)
              FloatingActionButton.large(
                heroTag: 'playPauseButton',
                onPressed: onPlayPause,
                child: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 32,
                ),
              ),
              
              const SizedBox(width: 16),
              
              // Next word button
              if (onNextWord != null)
                IconButton(
                  iconSize: 32,
                  onPressed: onNextWord,
                  icon: const Icon(Icons.skip_next),
                  tooltip: 'Next word',
                ),
            ],
          ),
        ],
      ),
    );
  }
}
