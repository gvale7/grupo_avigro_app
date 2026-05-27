import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const RootLayout());
}

class RootLayout extends StatelessWidget {
  const RootLayout({super.key});

  @override
  Widget build(BuildContext context) {
    // Equivalente ao <StatusBar style="light" />
    // Define a barra de status com ícones claros (para fundos escuros)
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Seu App de Frango',
      theme: ThemeData(
        // Equivalente ao contentStyle: { backgroundColor: '#FFFFFF' }
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
        useMaterial3: true,
      ),
      // O 'Stack' do Expo Router no Flutter é gerenciado pelo Navigator
      // 'headerShown: false' é configurado via o tema ou em cada rota
      home: const Placeholder(), // Substitua pela sua tela inicial (ex: Home())
    );
  }
}