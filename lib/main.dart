import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'routes/index.dart';
import 'pages/produtos.dart';
import 'pages/checkout.dart';
import 'pages/pedidos.dart';
import 'pages/login/login.dart';
import 'admin/admin_dashboard.dart';
import 'pages/profile/profile_page.dart';
import 'pages/auth_gate.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: kIsWeb
        ? const FirebaseOptions(
            apiKey: 'AIzaSyDkV5lJNPz8Oz_whWYeSLt2dNHod8ZPkGc',
            authDomain: 'grupo-avigro.firebaseapp.com',
            projectId: 'grupo-avigro',
            storageBucket: 'grupo-avigro.firebasestorage.app',
            messagingSenderId: '1050242132031',
            appId: '1:1050242132031:web:07354f453a7b5ec1e1b08a',
          )
        : const FirebaseOptions(
            apiKey: 'AIzaSyCdEhKaE230m3xALieKSyjVjSukMm5aTuA',
            appId: '1:1050242132031:android:cfde7de98c33430ee1b08a',
            messagingSenderId: '1050242132031',
            projectId: 'grupo-avigro',
            storageBucket: 'grupo-avigro.firebasestorage.app',
          ),
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeModeNotifier,
      builder: (context, themeMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Grupo Avigro',

          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,

          home: const AuthGate(),

          routes: {
            '/home': (context) => HomePage(
              onToggleTheme: toggleAppThemeMode,
              isDarkMode: themeMode == ThemeMode.dark,
            ),

            '/admin': (context) => const AdminDashboard(),
            '/produtos': (context) => const ProdutosPage(),
            '/checkout': (context) => const CheckoutPage(),
            '/pedidos': (context) => const PedidosPage(),
            '/login': (context) => const LoginPage(),
            '/profile': (context) => const ProfilePage(),
          },
        );
      },
    );
  }
}
