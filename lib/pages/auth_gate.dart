import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/user_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkUser();
  }

  Future<void> _checkUser() async {
    try {
      // Aguarda a primeira emissão do stream de authStateChanges(), que
      // garante que o estado de autenticação restaurado pelo Firebase Web
      // esteja disponível antes de decidirmos a rota.
      final user = await FirebaseAuth.instance.authStateChanges().first.timeout(
        const Duration(seconds: 6),
      );

      if (!mounted) return;

      if (user == null) {
        Navigator.of(context).pushReplacementNamed('/login');
        return;
      }

      final userService = UserService();
      final role = await userService.getUserRole(user.uid);
      if (!mounted) return;
      if (role == 'admin') {
        Navigator.of(context).pushReplacementNamed('/admin');
      } else {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } on Exception {
      // Em caso de timeout ou outro erro, tentamos um fallback rápido usando
      // currentUser; se não houver usuário, direcionamos para login.
      final fallback = FirebaseAuth.instance.currentUser;
      if (!mounted) return;
      if (fallback == null) {
        Navigator.of(context).pushReplacementNamed('/login');
        return;
      }
      try {
        final userService = UserService();
        final role = await userService.getUserRole(fallback.uid);
        if (!mounted) return;
        if (role == 'admin') {
          Navigator.of(context).pushReplacementNamed('/admin');
        } else {
          Navigator.of(context).pushReplacementNamed('/home');
        }
      } catch (_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed('/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
