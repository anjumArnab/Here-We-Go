import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/providers/service_providers.dart';
import 'core/services/notification_service.dart';
import 'features/home/views/homepage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Notifications must be ready before any chat message can arrive.
  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(
    ProviderScope(
      overrides: [
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: const HereWeGo(),
    ),
  );
}

class HereWeGo extends StatelessWidget {
  const HereWeGo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Here We Go',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(textTheme: GoogleFonts.poppinsTextTheme()),
      home: const Homepage(),
    );
  }
}
