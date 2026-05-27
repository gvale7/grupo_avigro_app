import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/produto.dart';

class ProdutoService {
  final CollectionReference _produtosRef = FirebaseFirestore.instance
      .collection('produtos');

  // Real-time Stream de produtos
  Stream<List<Produto>> get listarProdutos {
    return _produtosRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        // Mapeia adicionando o ID do Firestore no seu modelo interno
        final data = doc.data() as Map<String, dynamic>;
        return Produto(
          id: doc.id,
          nome: data['nome'] ?? '',
          descricao: data['descricao'] ?? '',
          preco: (data['preco'] ?? 0.0).toDouble(),
          imagem: data['imagem'] ?? '',
          categoria: data['categoria'] ?? 'Sem Categoria',
          ativo: data['ativo'] ?? true,
        );
      }).toList();
    });
  }

  // CREATE
  Future<void> adicionarProduto(Produto produto) async {
    await _produtosRef.add({
      'nome': produto.nome,
      'descricao': produto.descricao,
      'preco': produto.preco,
      'imagem': produto.imagem,
      'categoria': produto.categoria,
      'ativo': produto.ativo,
    });
  }

  // UPDATE
  Future<void> editarProduto(Produto produto) async {
    await _produtosRef.doc(produto.id).update({
      'nome': produto.nome,
      'descricao': produto.descricao,
      'preco': produto.preco,
      'imagem': produto.imagem,
      'categoria': produto.categoria,
      'ativo': produto.ativo,
    });
  }

  // DELETE
  Future<void> deletarProduto(String id) async {
    await _produtosRef.doc(id).delete();
  }

  // STATUS TOGGLE (Ativar/Desativar produto no catálogo)
  Future<void> alternarStatusProduto(String id, bool novoStatus) async {
    await _produtosRef.doc(id).update({'ativo': novoStatus});
  }
}
