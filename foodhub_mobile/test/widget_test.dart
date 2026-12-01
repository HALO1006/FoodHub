import 'package:flutter_test/flutter_test.dart';

import 'package:foodhub_mobile/app/app.dart';

void main() {
  testWidgets('FoodHubApp renders home page', (WidgetTester tester) async {
    await tester.pumpWidget(const FoodHubApp());

    expect(find.text('FoodHub'), findsOneWidget);
    expect(find.text('FoodHub Mobile'), findsOneWidget);
  });
}
