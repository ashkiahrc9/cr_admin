import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'providers/rental_provider.dart';
import 'firebase_options.dart';

// Global flag to check if Firebase is connected
bool isFirebaseConnected = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Try to initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    isFirebaseConnected = true;
  } catch (e) {
    debugPrint("---------------------------------------------------------");
    debugPrint("DEMO MODE: Firebase not connected yet. $e");
    debugPrint("---------------------------------------------------------");
    isFirebaseConnected = false;
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RentalProvider()),
      ],
      child: const CarRentalAdminApp(),
    ),
  );
}

class CarRentalAdminApp extends StatelessWidget {
  const CarRentalAdminApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Car Rental Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const LoginScreen(),
    );
  }
}
