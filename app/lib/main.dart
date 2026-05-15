import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'features/auth/login_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartSpiceApp());
}

class SmartSpiceApp extends StatelessWidget {
  const SmartSpiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Spice',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: const _FirebaseInitGate(child: AuthGate()),
    );
  }
}

class _FirebaseInitGate extends StatelessWidget {
  const _FirebaseInitGate({required this.child});

  final Widget child;

  Future<void> _init() async {
    // If platform config files (google-services.json / GoogleService-Info.plist)
    // are not added yet, initialization may throw. We surface a friendly message.
    await Firebase.initializeApp();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _init(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Firebase setup needed')),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Firebase is not configured for this app yet.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'To fix this:\n'
                    '1) Create a Firebase project\n'
                    '2) Add Android/iOS apps\n'
                    '3) Download and place:\n'
                    '   - android/app/google-services.json\n'
                    '   - ios/Runner/GoogleService-Info.plist\n'
                    '4) Enable Authentication → Email/Password\n'
                    '5) Run: flutter pub get\n\n'
                    'Then restart the app.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        }

        return child;
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: AuthService.authStateChanges(),
      builder: (context, snapshot) {
        // While checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Auth error')),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: ${snapshot.error}'),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }
        return DashboardScreen();
      },
    );
  }
}
