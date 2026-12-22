import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:weather_app/app.dart';
import 'package:weather_app/features/weather/application/weather_providers.dart';

void main() {
  testWidgets('shows a recoverable error when weather loading fails',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          weatherProvider.overrideWith(
            (ref) async => throw StateError('Simulated network failure'),
          ),
        ],
        child: const WeatherApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Weather data could not be loaded.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
