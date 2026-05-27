import 'package:flutter/foundation.dart';
import '../models/produto.dart';

// Modelo de Item do Carrinho
class ItemCarrinho {
  final Produto produto;
  int quantidade;

  ItemCarrinho({
    required this.produto,
    required this.quantidade,
  });
}

// Estado global simples do carrinho usando ChangeNotifier
class CarrinhoStore extends ChangeNotifier {
  List<ItemCarrinho> _items = [];

  // Getter para os itens (retorna uma cópia para manter a imutabilidade externa)
  List<ItemCarrinho> get items => List.unmodifiable(_items);

  void adicionar(Produto produto) {
    try {
      final existente = _items.firstWhere((item) => item.produto.id == produto.id);
      existente.quantidade += 1;
    } catch (e) {
      _items.add(ItemCarrinho(produto: produto, quantidade: 1));
    }
    notifyListeners();
  }

  void remover(String produtoId) {
    final index = _items.indexWhere((item) => item.produto.id == produtoId);
    
    if (index != -1) {
      if (_items[index].quantidade > 1) {
        _items[index].quantidade -= 1;
      } else {
        _items.removeAt(index);
      }
      notifyListeners();
    }
  }

  void removerTudo(String produtoId) {
    _items.removeWhere((item) => item.produto.id == produtoId);
    notifyListeners();
  }

  void limpar() {
    _items = [];
    notifyListeners();
  }

  double getTotal() {
    return _items.fold(0, (total, item) => total + (item.produto.preco * item.quantidade));
  }

  int getQuantidadeTotal() {
    return _items.fold(0, (total, item) => total + item.quantidade);
  }
}

// Instância global (Singleton)
final carrinho = CarrinhoStore();