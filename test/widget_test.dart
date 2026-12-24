import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/main.dart';

void main() {
  testWidgets('Android app bootstraps', (tester) async {
    await tester.pumpWidget(const SituLayoutApp());
    expect(find.text('SituLayout'), findsOneWidget);
  });
}
