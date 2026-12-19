import 'package:flutter_test/flutter_test.dart';
import 'package:teacher_sathi/main.dart';

void main() {
  testWidgets('Shows the app name on launch', (tester) async {
    await tester.pumpWidget(const TeacherSathiApp());

    expect(find.text('Teacher Sathi'), findsOneWidget);
  });
}
