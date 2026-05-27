import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../routes/index.dart' show AppBottomNavigationBar;
import '../models/pedido.dart';
import 'session.dart';

class PedidosPage extends StatefulWidget {
  const PedidosPage({super.key});

  @override
  State<PedidosPage> createState() => _PedidosPageState();
}

class _PedidosPageState extends State<PedidosPage> {
  bool _isAdmin = false;
  bool _adminCheckLoading = true;
  final CollectionReference _pedidosCollection = FirebaseFirestore.instance
      .collection('pedidos');

  @override
  void initState() {
    super.initState();
    _verificarSeEAdmin();
  }

  // Verifica se o usuário logado é admin usando o mesmo padrão de user_service
  Future<void> _verificarSeEAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isAdmin = false;
        _adminCheckLoading = false;
      });
      return;
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      final isAdmin =
          userDoc.exists &&
          (userDoc.data() as Map<String, dynamic>)['role'] == 'admin';

      setState(() {
        _isAdmin = isAdmin;
        _adminCheckLoading = false;
      });
    } catch (e) {
      setState(() {
        _isAdmin = false;
        _adminCheckLoading = false;
      });
    }
  }

  PedidoStatus _statusAtual(Pedido pedido) {
    if (pedido.status == PedidoStatus.cancelado ||
        pedido.status == PedidoStatus.reembolsoSolicitado) {
      return pedido.status;
    }
    if (pedido.status != PedidoStatus.recebido) {
      return pedido.status;
    }

    final diff = DateTime.now().difference(pedido.criadoEm);
    if (diff.inSeconds < 30) {
      return PedidoStatus.recebido;
    }
    if (diff.inSeconds < 60) {
      return PedidoStatus.preparando;
    }
    if (diff.inSeconds < 120) {
      return PedidoStatus.aCaminho;
    }
    return PedidoStatus.entregue;
  }

  String _statusLabel(PedidoStatus status) {
    switch (status) {
      case PedidoStatus.recebido:
        return 'Pedido recebido';
      case PedidoStatus.preparando:
        return 'Pedido sendo preparado';
      case PedidoStatus.aCaminho:
        return 'Pedido a caminho';
      case PedidoStatus.entregue:
        return 'Pedido entregue';
      case PedidoStatus.cancelado:
        return 'Pedido cancelado';
      case PedidoStatus.reembolsoSolicitado:
        return 'Reembolso solicitado';
    }
  }

  Color _statusColor(PedidoStatus status) {
    switch (status) {
      case PedidoStatus.recebido:
        return Colors.orange;
      case PedidoStatus.preparando:
        return Colors.amber;
      case PedidoStatus.aCaminho:
        return Colors.blue;
      case PedidoStatus.entregue:
        return Colors.green;
      case PedidoStatus.cancelado:
        return Colors.red;
      case PedidoStatus.reembolsoSolicitado:
        return Colors.deepPurple;
    }
  }

  bool _podeCancelar(Pedido pedido) {
    final status = _statusAtual(pedido);
    return (status == PedidoStatus.recebido ||
            status == PedidoStatus.preparando) &&
        !pedido.recebidoPeloCliente;
  }

  bool _podeSolicitarReembolso(Pedido pedido) {
    final status = _statusAtual(pedido);
    return status == PedidoStatus.entregue;
  }

  String _descricaoFormaPagamento(Pedido pedido) {
    switch (pedido.formaPagamento) {
      case 'pix':
        return 'PIX';
      case 'credito':
        return 'Cartão de Crédito';
      case 'debito':
        return 'Cartão de Débito';
      default:
        return pedido.formaPagamento;
    }
  }

  void _atualizarPedido(Pedido pedidoAtualizado) {
    final email = usuarioLogado;
    if (email == null) return;

    final pedidos = pedidosPorUsuario[email];
    if (pedidos == null) return;

    final index = pedidos.indexWhere((p) => p.id == pedidoAtualizado.id);
    if (index < 0) return;

    setState(() {
      pedidos[index] = pedidoAtualizado;
    });
  }

  // Marca o pedido como recebido pelo cliente
  Future<void> _marcarPedidoComoRecebido(String pedidoId) async {
    try {
      await FirebaseFirestore.instance
          .collection('pedidos')
          .doc(pedidoId)
          .update({'recebidoPeloCliente': true});

      // Atualiza a lista local
      final email = usuarioLogado;
      if (email != null) {
        final pedidos = pedidosPorUsuario[email];
        if (pedidos != null) {
          final index = pedidos.indexWhere((p) => p.id == pedidoId);
          if (index >= 0) {
            setState(() {
              pedidos[index] = pedidos[index].copyWith(
                recebidoPeloCliente: true,
              );
            });
          }
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Obrigado! Pedido confirmado como recebido.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao confirmar recebimento: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _mostrarConfirmacaoCancelamento(Pedido pedido) async {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final TextEditingController motivoController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          title: Text(
            'Cancelar pedido',
            style: TextStyle(color: isDarkMode ? Colors.white : Colors.black87),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Deseja cancelar este pedido e receber o valor de volta?',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: motivoController,
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
                decoration: InputDecoration(
                  labelText: 'Motivo (opcional)',
                  labelStyle: TextStyle(
                    color: isDarkMode ? Colors.grey[400] : Colors.grey,
                  ),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                    ),
                  ),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: isDarkMode ? Colors.grey[300] : Colors.black87,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text(
                'Confirmar',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      final motivo = motivoController.text.isNotEmpty
          ? motivoController.text
          : 'Cancelamento solicitado pelo cliente.';
      try {
        await FirebaseFirestore.instance
            .collection('pedidos')
            .doc(pedido.id)
            .update({'status': 'cancelado', 'motivoSolicitacao': motivo});
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao cancelar pedido: $e'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      _atualizarPedido(
        pedido.copyWith(
          status: PedidoStatus.cancelado,
          motivoSolicitacao: motivo,
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pedido cancelado. Reembolso será processado em breve.',
          ),
        ),
      );
    }
  }

  Future<void> _mostrarConfirmacaoReembolso(Pedido pedido) async {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final TextEditingController motivoController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          title: Text(
            'Solicitar reembolso',
            style: TextStyle(color: isDarkMode ? Colors.white : Colors.black87),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Reembolso será enviado via ${_descricaoFormaPagamento(pedido)}.',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: motivoController,
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
                decoration: InputDecoration(
                  labelText: 'Motivo do reembolso (opcional)',
                  labelStyle: TextStyle(
                    color: isDarkMode ? Colors.grey[400] : Colors.grey,
                  ),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                    ),
                  ),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Voltar',
                style: TextStyle(
                  color: isDarkMode ? Colors.grey[300] : Colors.black87,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
              ),
              child: const Text(
                'Solicitar',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      final motivo = motivoController.text.isNotEmpty
          ? motivoController.text
          : 'Solicitação de reembolso pelo cliente.';
      try {
        await FirebaseFirestore.instance
            .collection('pedidos')
            .doc(pedido.id)
            .update({
              'status': 'reembolsoSolicitado',
              'motivoSolicitacao': motivo,
            });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao solicitar reembolso: $e'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      _atualizarPedido(
        pedido.copyWith(
          status: PedidoStatus.reembolsoSolicitado,
          motivoSolicitacao: motivo,
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Reembolso solicitado com sucesso. Aguarde confirmação.',
          ),
        ),
      );
    }
  }

  Future<void> _abrirWhatsApp(BuildContext context) async {
    final uri = Uri(
      scheme: 'https',
      host: 'wa.me',
      path: '5598992513797',
      queryParameters: {
        'text': 'Olá Grupo Avigro. Preciso de ajuda com meus pedidos.',
      },
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = usuarioLogado;

    if (_adminCheckLoading) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFFC41E3A),
          title: const Text('Meus Pedidos'),
          centerTitle: true,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFFC41E3A)),
        ),
      );
    }

    // Se for admin, mostrar todos os pedidos do Firestore
    if (_isAdmin) {
      return _buildAdminView();
    }

    // Caso contrário, mostrar apenas os pedidos do cliente logado
    final pedidos = email == null ? [] : pedidosPorUsuario[email] ?? [];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFC41E3A),
        title: const Text('Meus Pedidos'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: email == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Faça login para ver seus pedidos.',
                      style: TextStyle(
                        fontSize: 18,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () =>
                          Navigator.pushReplacementNamed(context, '/login'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC41E3A),
                      ),
                      child: const Text('Ir para o login'),
                    ),
                  ],
                ),
              )
            : pedidos.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Você ainda não fez nenhum pedido.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Quando você finalizar um pedido, ele aparecerá aqui com o status e o resumo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.grey[300]
                            : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () =>
                          Navigator.pushReplacementNamed(context, '/produtos'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC41E3A),
                      ),
                      child: const Text(
                        'Ver produtos',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => _abrirWhatsApp(context),
                      icon: const Icon(Icons.chat, color: Colors.white),
                      label: const Text(
                        'Fale conosco no WhatsApp',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: () async {
                  await Future.delayed(const Duration(milliseconds: 300));
                },
                child: ListView.builder(
                  itemCount: pedidos.length + 1,
                  itemBuilder: (context, index) {
                    if (index == pedidos.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: ElevatedButton.icon(
                          onPressed: () => _abrirWhatsApp(context),
                          icon: const Icon(Icons.chat, color: Colors.white),
                          label: const Text(
                            'Fale conosco no WhatsApp',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      );
                    }

                    final pedido = pedidos[index];
                    final status = _statusAtual(pedido);
                    final podeCancelar = _podeCancelar(pedido);
                    final podeReembolsar = _podeSolicitarReembolso(pedido);
                    return _buildClientePedidoCard(
                      pedido,
                      status,
                      podeCancelar,
                      podeReembolsar,
                    );
                  },
                ),
              ),
      ),
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 2),
    );
  }

  // Interface para Admin - mostra todos os pedidos do Firestore
  Widget _buildAdminView() {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFC41E3A),
        title: const Text('Todos os Pedidos'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _pedidosCollection
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFC41E3A)),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            final isDarkMode = Theme.of(context).brightness == Brightness.dark;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inbox,
                    size: 64,
                    color: isDarkMode ? Colors.grey[400] : Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhum pedido registrado',
                    style: TextStyle(
                      fontSize: 18,
                      color: isDarkMode ? Colors.grey[300] : Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 300));
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final dados = doc.data() as Map<String, dynamic>;

                return _buildAdminPedidoCard(doc.id, dados);
              },
            ),
          );
        },
      ),
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 2),
    );
  }

  // Card de pedido para visualização do Cliente
  Widget _buildClientePedidoCard(
    Pedido pedido,
    PedidoStatus status,
    bool podeCancelar,
    bool podeReembolsar,
  ) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: DefaultTextStyle(
        style: TextStyle(color: isDarkMode ? Colors.white : Colors.black87),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Pedido #${pedido.id}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Align(
                    alignment: Alignment.topRight,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: MouseRegion(
                        cursor:
                            pedido.status == PedidoStatus.recebido &&
                                !pedido.recebidoPeloCliente
                            ? SystemMouseCursors.click
                            : MouseCursor.defer,
                        child: GestureDetector(
                          onTap:
                              pedido.status == PedidoStatus.recebido &&
                                  !pedido.recebidoPeloCliente
                              ? () => _marcarPedidoComoRecebido(pedido.id)
                              : null,
                          child: Chip(
                            backgroundColor: pedido.recebidoPeloCliente
                                ? Colors.green.withOpacity(0.22)
                                : (pedido.status == PedidoStatus.recebido &&
                                          !pedido.recebidoPeloCliente
                                      ? Colors.green.withOpacity(0.22)
                                      : _statusColor(status).withOpacity(0.22)),
                            side: BorderSide(
                              color: pedido.recebidoPeloCliente
                                  ? Colors.green.withOpacity(0.35)
                                  : (pedido.status == PedidoStatus.recebido &&
                                            !pedido.recebidoPeloCliente
                                        ? Colors.green.withOpacity(0.35)
                                        : _statusColor(
                                            status,
                                          ).withOpacity(0.35)),
                              width: 1.5,
                            ),
                            label: Text(
                              pedido.recebidoPeloCliente
                                  ? '✓ Confirmado'
                                  : (pedido.status == PedidoStatus.recebido &&
                                            !pedido.recebidoPeloCliente
                                        ? 'Confirmar entrega'
                                        : _statusLabel(status)),
                              style: TextStyle(
                                color: pedido.recebidoPeloCliente
                                    ? Colors.green
                                    : (pedido.status == PedidoStatus.recebido &&
                                              !pedido.recebidoPeloCliente
                                          ? Colors.green
                                          : _statusColor(status)),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Total: R\$ ${pedido.total.toStringAsFixed(2).replaceAll('.', ',')}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Pagamento: ${_descricaoFormaPagamento(pedido)}'),
            const SizedBox(height: 8),
            if (pedido.endereco.isNotEmpty) Text('Entrega: ${pedido.endereco}'),
            if (pedido.observacoes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Observações: ${pedido.observacoes}'),
            ],
            if (pedido.motivoSolicitacao != null) ...[
              const SizedBox(height: 8),
              Text(
                'Motivo: ${pedido.motivoSolicitacao!}',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 12),
            const Text('Itens:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...pedido.itens.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.nome} x${item.quantidade}',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'R\$ ${(item.preco * item.quantidade).toStringAsFixed(2).replaceAll('.', ',')}',
                    ),
                  ],
                ),
              ),
            ),
            if (pedido.cartaoMascarado.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Cartão: ${pedido.cartaoMascarado}'),
            ],
            const SizedBox(height: 12),
            if (podeCancelar)
              ElevatedButton.icon(
                onPressed: () => _mostrarConfirmacaoCancelamento(pedido),
                icon: const Icon(Icons.cancel, color: Colors.white),
                label: const Text(
                  'Cancelar pedido',
                  style: TextStyle(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              )
            else if (pedido.recebidoPeloCliente)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? Colors.green.shade900
                      : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Pedido já confirmado. Obrigado por avisar!',
                  style: TextStyle(
                    color: isDarkMode ? Colors.green.shade100 : Colors.black87,
                  ),
                ),
              )
            else if (status == PedidoStatus.aCaminho)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? Colors.blue.shade900
                      : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Pedido em trânsito. Para alterações, contate nosso WhatsApp.',
                  style: TextStyle(
                    color: isDarkMode ? Colors.blue.shade100 : Colors.black87,
                  ),
                ),
              )
            else if (podeReembolsar)
              ElevatedButton.icon(
                onPressed: () => _mostrarConfirmacaoReembolso(pedido),
                icon: const Icon(Icons.request_quote, color: Colors.white),
                label: const Text(
                  'Reembolso/Cancelar pedido',
                  style: TextStyle(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                ),
              )
            else if (status == PedidoStatus.cancelado)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.red.shade900 : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Seu pedido foi cancelado. Reembolso em processamento.',
                  style: TextStyle(
                    color: isDarkMode ? Colors.red.shade100 : Colors.black87,
                  ),
                ),
              )
            else if (status == PedidoStatus.reembolsoSolicitado)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? Colors.deepPurple.shade900
                      : Colors.deepPurple.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Reembolso solicitado para ${_descricaoFormaPagamento(pedido)}. Aguarde confirmação.',
                  style: TextStyle(
                    color: isDarkMode
                        ? Colors.deepPurple.shade100
                        : Colors.black87,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Card de pedido para visualização do Admin
  Widget _buildAdminPedidoCard(String pedidoId, Map<String, dynamic> dados) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final timestamp = dados['timestamp'] as Timestamp?;
    final dataPedido = timestamp?.toDate() ?? DateTime.now();
    final status = (dados['status'] ?? 'pendente').toString().toLowerCase();
    final motivoCancelamento = dados['motivoSolicitacao']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkMode ? Colors.grey[700]! : Colors.grey[200]!,
        ),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho com ID e Status
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pedido #$pedidoId',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cliente: ${dados['nomeCliente'] ?? 'Sem nome'}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDarkMode ? Colors.grey[300] : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Data: ${dataPedido.day}/${dataPedido.month}/${dataPedido.year} ${dataPedido.hour}:${dataPedido.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode ? Colors.grey[400] : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              if (status != 'recebido' && status != 'cancelado')
                Chip(
                  backgroundColor: _obterCorStatus(status).withOpacity(0.2),
                  label: Text(
                    dados['status'] ?? 'Pendente',
                    style: TextStyle(
                      color: _obterCorStatus(status),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const Divider(height: 16),
          // Informações do Cliente
          Text(
            'Email: ${dados['emailCliente'] ?? 'Sem email'}',
            style: TextStyle(
              fontSize: 12,
              color: isDarkMode ? Colors.grey[300] : Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Telefone: ${dados['telefoneCliente'] ?? 'Sem telefone'}',
            style: TextStyle(
              fontSize: 12,
              color: isDarkMode ? Colors.grey[300] : Colors.black87,
            ),
          ),
          if (dados['recebidoPeloCliente'] == true) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Recebido pelo cliente',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (status == 'cancelado') ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pedido cancelado pelo cliente',
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (motivoCancelamento != null &&
                      motivoCancelamento.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Motivo: $motivoCancelamento',
                      style: TextStyle(color: Colors.red.shade800),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Itens do Pedido
          Text(
            'Itens: ${(dados['itens'] as List?)?.fold<int>(0, (sum, item) => sum + (item['quantidade'] as int? ?? 1)) ?? 0}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: isDarkMode ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          if (dados['itens'] != null && (dados['itens'] as List).isNotEmpty)
            ...((dados['itens'] as List).map((item) {
              final quantidade = item['quantidade'] ?? 0;
              final nome = item['nome'] ?? 'Produto sem nome';
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '• $nome (x$quantidade)',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.grey[300] : Colors.black87,
                  ),
                ),
              );
            })),
          const SizedBox(height: 12),
          // Total e Endereço
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: R\$ ${(dados['total'] ?? 0).toString().replaceAll('.', ',')}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFFC41E3A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (dados['endereco'] != null &&
              (dados['endereco'] as String).isNotEmpty)
            Text(
              'Endereço: ${dados['endereco']}',
              style: TextStyle(
                fontSize: 12,
                color: isDarkMode ? Colors.grey[300] : Colors.black87,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 12),
          // Botão de Ação
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _mostrarDetalhesAdminPedido(pedidoId, dados),
              icon: const Icon(Icons.visibility),
              label: const Text('Ver Detalhes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC41E3A),
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Cor do status do pedido para admin
  Color _obterCorStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pendente':
        return Colors.orange;
      case 'preparando':
        return Colors.blue;
      case 'saiu para entrega':
      case 'a caminho':
        return Colors.purple;
      case 'entregue':
        return Colors.green;
      case 'cancelado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Mostrar detalhes completos do pedido para admin
  void _mostrarDetalhesAdminPedido(
    String pedidoId,
    Map<String, dynamic> dados,
  ) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text(
          'Pedido #$pedidoId',
          style: TextStyle(color: isDarkMode ? Colors.white : Colors.black87),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetalheLinha(
                'Cliente',
                dados['nomeCliente'] ?? '-',
                isDarkMode,
              ),
              _buildDetalheLinha(
                'Email',
                dados['emailCliente'] ?? '-',
                isDarkMode,
              ),
              _buildDetalheLinha(
                'Telefone',
                dados['telefoneCliente'] ?? '-',
                isDarkMode,
              ),
              _buildDetalheLinha('Status', dados['status'] ?? '-', isDarkMode),
              if (dados['motivoSolicitacao'] != null &&
                  (dados['motivoSolicitacao'] as String).trim().isNotEmpty)
                _buildDetalheLinha(
                  'Motivo',
                  dados['motivoSolicitacao'],
                  isDarkMode,
                ),
              _buildDetalheLinha(
                'Total',
                'R\$ ${dados['total'] ?? 0}',
                isDarkMode,
              ),
              if (dados['recebidoPeloCliente'] == true) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.green.shade700,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '✓ Confirmado pelo cliente',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              _buildDetalheLinha(
                'Endereço',
                dados['endereco'] ?? '-',
                isDarkMode,
              ),
              if (dados['observacoes'] != null &&
                  (dados['observacoes'] as String).isNotEmpty)
                _buildDetalheLinha(
                  'Observações',
                  dados['observacoes'],
                  isDarkMode,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetalheLinha(String label, String valor, bool isDarkMode) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: isDarkMode ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: TextStyle(
              fontSize: 12,
              color: isDarkMode ? Colors.grey[300] : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
