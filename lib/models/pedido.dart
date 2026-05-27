class PedidoItem {
  final String produtoId;
  final String nome;
  final String imagem;
  final double preco;
  final int quantidade;

  PedidoItem({
    required this.produtoId,
    required this.nome,
    required this.imagem,
    required this.preco,
    required this.quantidade,
  });
}

enum PedidoStatus {
  recebido,
  preparando,
  aCaminho,
  entregue,
  cancelado,
  reembolsoSolicitado,
}

class Pedido {
  final String id;
  final String usuarioEmail;
  final List<PedidoItem> itens;
  final double subtotal;
  final double taxaEntrega;
  final double total;
  final String tipoEntrega;
  final String formaPagamento;
  final String endereco;
  final String observacoes;
  final String cartaoMascarado;
  final DateTime criadoEm;
  final PedidoStatus status;
  final String? motivoSolicitacao;
  final bool recebidoPeloCliente;

  Pedido({
    required this.id,
    required this.usuarioEmail,
    required this.itens,
    required this.subtotal,
    required this.taxaEntrega,
    required this.total,
    required this.tipoEntrega,
    required this.formaPagamento,
    required this.endereco,
    required this.observacoes,
    required this.cartaoMascarado,
    required this.criadoEm,
    required this.status,
    this.motivoSolicitacao,
    this.recebidoPeloCliente = false,
  });

  Pedido copyWith({
    String? id,
    String? usuarioEmail,
    List<PedidoItem>? itens,
    double? subtotal,
    double? taxaEntrega,
    double? total,
    String? tipoEntrega,
    String? formaPagamento,
    String? endereco,
    String? observacoes,
    String? cartaoMascarado,
    DateTime? criadoEm,
    PedidoStatus? status,
    String? motivoSolicitacao,
    bool? recebidoPeloCliente,
  }) {
    return Pedido(
      id: id ?? this.id,
      usuarioEmail: usuarioEmail ?? this.usuarioEmail,
      itens: itens ?? this.itens,
      subtotal: subtotal ?? this.subtotal,
      taxaEntrega: taxaEntrega ?? this.taxaEntrega,
      total: total ?? this.total,
      tipoEntrega: tipoEntrega ?? this.tipoEntrega,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      endereco: endereco ?? this.endereco,
      observacoes: observacoes ?? this.observacoes,
      cartaoMascarado: cartaoMascarado ?? this.cartaoMascarado,
      criadoEm: criadoEm ?? this.criadoEm,
      status: status ?? this.status,
      motivoSolicitacao: motivoSolicitacao ?? this.motivoSolicitacao,
      recebidoPeloCliente: recebidoPeloCliente ?? this.recebidoPeloCliente,
    );
  }
}
