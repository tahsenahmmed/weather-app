import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:weather_app/app.dart';
import 'package:weather_app/features/weather/application/weather_providers.dart';
import 'package:weather_app/features/weather/data/weather_models.dart';

void main() {
  testWidgets('shows a recoverable error when weather loading fails',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          weatherProvider.overrideWith(
            _FailingWeatherNotifier.new,
          ),
        ],
        child: const WeatherApp(),
      ),
    );

    // The animated weather background repeats forever, so pump a bounded
    // frame instead of waiting for all animations to settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Weather data could not be loaded.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _FailingWeatherNotifier extends WeatherNotifier {
  @override
  Future<WeatherSnapshot> build() async {
    throw StateError('Simulated network failure');
  }
}
