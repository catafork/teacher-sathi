import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TeacherSathiApp());
}

class TeacherSathiApp extends StatelessWidget {
  const TeacherSathiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Teacher Sathi',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Color(0xFFF8F7F2),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF126455),
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 48,
                      color: Color(0xFFFFE5A2),
                    ),
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'Teacher Sathi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                    color: Color(0xFF143E36),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
