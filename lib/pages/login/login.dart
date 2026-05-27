import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:grupo_avigro_2/routes/index.dart';
import 'package:grupo_avigro_2/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../admin/admin_dashboard.dart'; // Certifique-se de criar este arquivo

import 'cards/cards.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _loginController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _resetEmailController = TextEditingController();

  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscureText = true;

  final Color vermelhoAvigro = const Color(0xFFC41E3A);
  final Color successGreen = const Color(0xFF4CAF50);
  final Color brancoPuro = Colors.white;
  final Color overlayEscuro = Colors.black.withAlpha(115);

  // Utilizando os nossos serviços customizados
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();

  Future<void> _handleAuth() async {
    if (_isLoading) return;

    final email = _loginController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Por favor, preencha os campos obrigatórios.');
      return;
    }

    if (password.length < 6) {
      _showSnackBar('A senha deve ter no mínimo 6 caracteres.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        // Realiza login pelo nosso serviço
        User? user = await _authService.signIn(email, password);

        if (user != null) {
          // Atualiza último login
          await _userService.firestore
              .collection('usuarios')
              .doc(user.uid)
              .update({'ultimoLogin': FieldValue.serverTimestamp()});

          // Busca a role do usuário para decidir a rota
          String role = await _userService.getUserRole(user.uid);

          if (mounted) {
            _showSnackBar(
              'Login realizado com sucesso!',
              backgroundColor: successGreen,
            );

            // Roteamento inteligente baseado na Role do banco
            if (role == 'admin') {
              // Remove todas as rotas anteriores e abre o dashboard admin
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/admin', (route) => false);
            } else {
              // Remove todas as rotas anteriores e abre a Home como raiz
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/home', (route) => false);
            }
          }
        }
      } else {
        if (password != _confirmPasswordController.text.trim()) {
          _showSnackBar('As senhas não coincidem!');
          setState(() => _isLoading = false);
          return;
        }

        // Cadastro utilizando nosso AuthService
        User? user = await _authService.signUp(email, password);

        if (user != null) {
          // Cria o documento no Firestore com a role 'cliente' nativa
          await _userService.cadastrarUsuarioNoFirestore(
            uid: user.uid,
            nome: email.split('@')[0], // Nome provisório antes do @
            email: email,
          );

          if (mounted) {
            _showSnackBar(
              'Conta criada com sucesso!',
              backgroundColor: successGreen,
            );

            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil('/home', (route) => false);
          }
        }
      }
    } catch (e) {
      debugPrint('ERRO AUTH: $e');
      if (mounted) {
        _showSnackBar(AuthService.translateFirebaseError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _resetEmailController.text.trim();

    if (email.isEmpty) {
      _showSnackBar('Digite um e-mail válido.');
      return;
    }

    try {
      await _authService.sendPasswordResetEmail(email);

      if (mounted) {
        _showSnackBar(
          'Verifique sua caixa de entrada.',
          backgroundColor: successGreen,
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) _showSnackBar(AuthService.translateFirebaseError(e));
    }
  }

  void _showForgotPasswordDialog() {
    _resetEmailController.text = _loginController.text.trim();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recuperar senha'),
        content: TextField(
          controller: _resetEmailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'E-mail',
            prefixIcon: Icon(Icons.alternate_email),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: _handleForgotPassword,
            style: ElevatedButton.styleFrom(backgroundColor: vermelhoAvigro),
            child: const Text(
              'Enviar link',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(
    String message, {
    Color backgroundColor = const Color(0xFFC41E3A),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: backgroundColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/imagem de fundo da página de login.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(child: Container(color: overlayEscuro)),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  Transform.translate(
                    offset: const Offset(0, -80),
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/images/logo_avigro.png',
                          width: 450,
                          height: 450,
                          fit: BoxFit.contain,
                        ),
                        Transform.translate(
                          offset: const Offset(0, -120),
                          child: Column(
                            children: [
                              const Text(
                                'Grupo Avigro',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                'Frango de qualidade na sua mesa',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white.withAlpha(204),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -100),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 150,
                            child: CarouselSlider(
                              options: CarouselOptions(
                                autoPlay: true,
                                enlargeCenterPage: true,
                                viewportFraction: 1,
                                aspectRatio: 2.0,
                                enlargeStrategy:
                                    CenterPageEnlargeStrategy.height,
                              ),
                              items: getCompanyCards(),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildAuthForm(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthForm() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: brancoPuro.withAlpha(242),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(51),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _buildTabButton(
                  "Entrar",
                  _isLogin,
                  () => setState(() => _isLogin = true),
                ),
                _buildTabButton(
                  "Criar Conta",
                  !_isLogin,
                  () => setState(() => _isLogin = false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          _buildTextField(
            _loginController,
            'E-mail',
            Icons.alternate_email,
            false,
          ),
          const SizedBox(height: 15),
          _buildTextField(
            _passwordController,
            'Senha',
            Icons.lock_outline,
            true,
          ),
          if (!_isLogin) ...[
            const SizedBox(height: 15),
            _buildTextField(
              _confirmPasswordController,
              'Confirmar Senha',
              Icons.check_circle_outline,
              true,
            ),
          ],
          if (_isLogin) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: _showForgotPasswordDialog,
                child: Text(
                  'Esqueci minha senha',
                  style: TextStyle(
                    color: vermelhoAvigro,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleAuth,
              style: ElevatedButton.styleFrom(
                backgroundColor: vermelhoAvigro,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 5,
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      _isLogin ? 'LOGIN' : 'CADASTRAR',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 1.1,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, bool isActive, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? vermelhoAvigro : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? Colors.white : Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon,
    bool isPassword,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: isPassword
          ? TextInputType.text
          : TextInputType.emailAddress,
      inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
      obscureText: isPassword ? _obscureText : false,
      style: const TextStyle(color: Colors.black),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: vermelhoAvigro),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() {
                    _obscureText = !_obscureText;
                  });
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: vermelhoAvigro),
        ),
      ),
    );
  }
}
