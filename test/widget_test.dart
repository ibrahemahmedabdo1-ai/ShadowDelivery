import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Shadow Delivery widget test harness renders', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: Text('Shadow Delivery')),
      ),
    );

    expect(find.text('Shadow Delivery'), findsOneWidget);
  });
}
