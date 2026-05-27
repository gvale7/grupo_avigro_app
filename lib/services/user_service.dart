import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // Busca a role do usuário no banco. Se não encontrar ou der erro, assume 'cliente'
  Future<String> getUserRole(String uid) async {
    try {
      DocumentSnapshot doc = await firestore
          .collection('usuarios')
          .doc(uid)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        return data['role'] ?? 'cliente';
      }
      return 'cliente';
    } catch (e) {
      return 'cliente';
    }
  }

  // Salva os dados do usuário no Firestore no momento do cadastro (Sign Up)
  Future<void> cadastrarUsuarioNoFirestore({
    required String uid,
    required String nome,
    required String email,
  }) async {
    await firestore.collection('usuarios').doc(uid).set({
      'nome': nome,
      'email': email,
      'role': 'cliente', // Todo novo usuário padrão começa como cliente
    });
  }

  Future<void> adicionarCarrinho({
    required String uid,
    required String produtoId,
    required String nome,
    required String imagem,
    required int quantidade,
    required double preco,
  }) async {
    await firestore.collection('usuarios').doc(uid).collection('carrinho').add({
      'produtoId': produtoId,
      'nome': nome,
      'imagem': imagem,
      'quantidade': quantidade,
      'preco': preco,
    });
  }
}
