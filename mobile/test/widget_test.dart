import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arc_mobile/core/theme/arc_design_system.dart';
import 'package:arc_mobile/core/widgets/dynamic_widget_builder.dart';
import 'package:arc_mobile/core/models/device_model.dart';

void main() {
  group('ARCTheme', () {
    test('colors are defined correctly', () {
      expect(ARCColors.background, isNotNull);
      expect(ARCColors.primary, isNotNull);
      expect(ARCColors.secondary, isNotNull);
      expect(ARCColors.textPrimary, isNotNull);
    });

    test('theme brightness is dark', () {
      final theme = ARCTheme.darkTheme;
      expect(theme.brightness, Brightness.dark);
    });

    test('primary color is electric mint', () {
      final theme = ARCTheme.darkTheme;
      expect(theme.colorScheme.primary, ARCColors.primary);
    });

    test('card theme has sharp corners', () {
      final theme = ARCTheme.darkTheme;
      final cardTheme = theme.cardTheme;
      expect(cardTheme.shape, isA<RoundedRectangleBorder>());
      final shape = cardTheme.shape as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.zero);
    });
  });

  group('DynamicWidgetBuilder', () {
    testWidgets('builds device card correctly', (tester) async {
      final spec = {
        'type': 'DeviceCard',
        'title': 'Test Device',
        'subtitle': 'Test',
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: ARCTheme.darkTheme,
          home: Scaffold(
            body: DynamicWidgetBuilder.build(spec, {}),
          ),
        ),
      );
    });

    testWidgets('handles unknown type gracefully', (tester) async {
      final spec = {
        'type': 'unknown_widget_type',
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: ARCTheme.darkTheme,
          home: Scaffold(
            body: DynamicWidgetBuilder.build(spec, {}),
          ),
        ),
      );
    });

    testWidgets('handles empty spec gracefully', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ARCTheme.darkTheme,
          home: Scaffold(
            body: DynamicWidgetBuilder.build({}, {}),
          ),
        ),
      );
    });
  });

  group('DeviceType', () {
    test('DeviceType enum parsing', () {
      expect(DeviceType.fromString('ev_charger'), DeviceType.evCharger);
      expect(DeviceType.fromString('battery'), DeviceType.battery);
      expect(DeviceType.fromString('solar_inverter'), DeviceType.solarInverter);
      expect(DeviceType.fromString('unknown'), DeviceType.unknown);
    });
  });
}
