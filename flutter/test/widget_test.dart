import 'package:flutter_test/flutter_test.dart';
import 'package:teacher_sathi/main.dart';

void main() {
  testWidgets('shows Teacher Sathi on startup', (tester) async {
    await tester.pumpWidget(const TeacherSathiApp());
    expect(find.text('Teacher Sathi'), findsOneWidget);
  });
}
