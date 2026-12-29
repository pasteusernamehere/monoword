import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Debug screen to capture what happens when sliders are dragged.
/// This will help diagnose the navigation bug.
class SliderDebugScreen extends ConsumerStatefulWidget {
  const SliderDebugScreen({super.key});

  @override
  ConsumerState<SliderDebugScreen> createState() => _SliderDebugScreenState();
}

class _SliderDebugScreenState extends ConsumerState<SliderDebugScreen> {
  double _wpmValue = 300.0;
  double _fontSizeValue = 24.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Slider Debug'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'WPM Slider',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Slider(
              value: _wpmValue,
              min: 100,
              max: 1000,
              divisions: 90,
              label: '${_wpmValue.round()}',
              onChanged: (value) {
                print('=== WPM SLIDER CHANGED ===');
                print('New value: $value');
                print('Old value: $_wpmValue');
                setState(() {
                  _wpmValue = value;
                });
                print('After setState, new value: $_wpmValue');
              },
              onChangeStart: (value) {
                print('=== WPM SLIDER START ===');
                print('Start value: $value');
              },
              onChangeEnd: (value) {
                print('=== WPM SLIDER END ===');
                print('End value: $value');
              },
            ),
            Text('Current WPM: ${_wpmValue.round()}'),
            const SizedBox(height: 32),
            const Text(
              'Font Size Slider',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Slider(
              value: _fontSizeValue,
              min: 12,
              max: 48,
              divisions: 36,
              label: _fontSizeValue.toStringAsFixed(1),
              onChanged: (value) {
                print('=== FONT SIZE SLIDER CHANGED ===');
                print('New value: $value');
                print('Old value: $_fontSizeValue');
                setState(() {
                  _fontSizeValue = value;
                });
                print('After setState, new value: $_fontSizeValue');
              },
              onChangeStart: (value) {
                print('=== FONT SIZE SLIDER START ===');
                print('Start value: $value');
              },
              onChangeEnd: (value) {
                print('=== FONT SIZE SLIDER END ===');
                print('End value: $value');
              },
            ),
            Text('Current Font Size: ${_fontSizeValue.toStringAsFixed(1)}'),
          ],
        ),
      ),
    );
  }
}