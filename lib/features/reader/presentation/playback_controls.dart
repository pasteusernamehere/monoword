import 'package:flutter/material.dart';

/// Playback controls for the RSVP reader.
/// 
/// Provides play/pause button and WPM (words per minute) slider.
class PlaybackControls extends StatelessWidget {
  const PlaybackControls({
    super.key,
    required this.isPlaying,
    required this.onPlayPause,
    required this.wpm,
    required this.onWpmChanged,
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
            color: Colors.black.withOpacity(0.1),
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
          
          // Play/pause button
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FloatingActionButton.large(
                heroTag: 'playPauseButton',
                onPressed: onPlayPause,
                child: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 32,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
