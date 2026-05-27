import 'package:cloud_firestore/cloud_firestore.dart';

class PedidoService {
  final FirebaseFirestore firestore =
      FirebaseFirestore.instance;

  Future<void> criarPedido({
    required String uid,
    required List itens,
    required double valorTotal,
  }) async {
    await firestore.collection('pedidos').add({
      'usuarioId': uid,
      'status': 'pendente',
      'valorTotal': valorTotal,
      'createdAt': Timestamp.now(),
      'itens': itens,
    });
  }
}