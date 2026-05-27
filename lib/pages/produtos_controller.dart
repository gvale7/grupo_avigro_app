import 'package:flutter/material.dart';
import '../models/produto.dart';

class ProdutosController extends ChangeNotifier {
  String _categoriaSelecionada = 'Congelados Inteiros';
  String _busca = '';
  final List<String> categorias = ['Congelados Inteiros', 'Cortes Congelados', 'Processados'];

  // Getters
  String get categoriaSelecionada => _categoriaSelecionada;
  String get busca => _busca;

  // Lógica de filtragem
  List<Produto> get produtosFiltrados {
    return produtos.where((produto) {
      final matchCategoria = produto.categoria == _categoriaSelecionada;
      final matchBusca = produto.nome.toLowerCase().contains(_busca.toLowerCase()) ||
                         produto.descricao.toLowerCase().contains(_busca.toLowerCase());
      return matchCategoria && matchBusca;
    }).toList();
  }

  // Setters com notificação de mudança
  void selecionarCategoria(String categoria) {
    _categoriaSelecionada = categoria;
    notifyListeners(); // Avisa a UI para atualizar
  }

  void atualizarBusca(String texto) {
    _busca = texto;
    notifyListeners(); // Avisa a UI para atualizar
  }

  void limparBusca() {
    _busca = '';
    notifyListeners();
  }
}
