import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/main.dart';

void main() {
  testWidgets('shows WaterWidget placeholder', (WidgetTester tester) async {
    await tester.pumpWidget(const WaterWidgetApp());

    expect(find.text('WaterWidget'), findsOneWidget);
  });
}
