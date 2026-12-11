import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/realtime_sync_provider.dart';
import 'screens/splash_screen.dart';

import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        // Bridges AuthProvider → RealtimeSyncProvider so the sync layer
        // always knows whether the current user is an admin or a student.
        // This ensures system push notifications are ONLY sent to students.
        ChangeNotifierProxyProvider<AuthProvider, RealtimeSyncProvider>(
          create: (_) => RealtimeSyncProvider(),
          update: (_, auth, syncProvider) {
            syncProvider!.setUserRole(isAdmin: auth.isAdmin);
            return syncProvider;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Brain Builders Abacus',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primaryColor: const Color(0xFF007AFF),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF007AFF),
            primary: const Color(0xFF007AFF),
            secondary: const Color(0xFFFFCC00),
          ),
          scaffoldBackgroundColor: const Color(0xFFF2F6FC),
          useMaterial3: true,
          fontFamily: 'Inter', // Fits standard default fallback clean rendering
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
