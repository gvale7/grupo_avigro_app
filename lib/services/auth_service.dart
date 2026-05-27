import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static String? _localEmail;
  static String? _localPassword;

  static String? get localEmail => _localEmail;
  static String? get localPassword => _localPassword;

  static set localEmail(String? value) => _localEmail = value;
  static set localPassword(String? value) => _localPassword = value;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  String? get currentUserEmail => _localEmail ?? _auth.currentUser?.email;

  // Ajustado para retornar o User para que a tela de login saiba quem se conectou
  Future<User?> signIn(String email, String password) async {
    UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user;
  }

  // Ajustado para retornar o User para podermos criar o documento no Firestore em seguida
  Future<User?> signUp(String email, String password) async {
    UserCredential credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> updatePassword(String newPassword) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Nenhum usuário logado.');
    await user.updatePassword(newPassword);
  }

  static String translateFirebaseError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'O endereço de e-mail informado não é válido.';
        case 'user-disabled':
          return 'Esta conta foi desativada.';
        case 'user-not-found':
          return 'Não encontramos uma conta com este e-mail.';
        case 'wrong-password':
          return 'Senha incorreta. Tente novamente.';
        case 'email-already-in-use':
          return 'Este e-mail já está cadastrado.';
        case 'operation-not-allowed':
          return 'Operação não permitida. Entre em contato com o suporte.';
        case 'weak-password':
          return 'A senha é muito fraca. Use pelo menos 6 caracteres.';
        case 'network-request-failed':
          return 'Falha de conexão. Verifique sua internet.';
        case 'too-many-requests':
          return 'Muitas tentativas. Tente novamente mais tarde.';
        case 'invalid-credential':
          return 'E-mail ou senha incorretos. Se ainda não tem conta, cadastre-se primeiro.';
        default:
          return 'Erro de autenticação: ${error.message}';
      }
    }
    return 'Ocorreu um erro inesperado. Tente novamente.';
  }

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
    return emailRegex.hasMatch(trimmed);
  }
}
