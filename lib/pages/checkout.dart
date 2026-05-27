import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/pedido.dart';
import 'carrinho.dart';
import 'session.dart';
import '../routes/index.dart' show AppBottomNavigationBar;
// produto.dart é importado em carrinho.dart para ItemCarrinho

class Cores {
  static const vermelho = Color(0xFFC41E3A);
  static const vermelhoEscuro = Color(0xFF8B0000);
  static const amarelo = Color(0xFFFFD700);
  static const branco = Color(0xFFFFFFFF);
  static const cinzaClaro = Color(0xFFF5F5F5);
  static const cinza = Color(0xFF666666);
  static const preto = Color(0xFF1A1A1A);
  static const verde = Color(0xFF28A745);
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final double taxaEntrega = 5.0;
  String _tipoEntrega = 'retirada'; // 'retirada' ou 'entrega'
  String _formaPagamento = 'pix'; // 'pix', 'credito', 'debito'
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _telefoneController = TextEditingController();
  final TextEditingController _enderecoController = TextEditingController();
  final TextEditingController _observacoesController = TextEditingController();
  final TextEditingController _cartaoNumeroController = TextEditingController();
  final TextEditingController _cartaoValidadeController =
      TextEditingController();
  final TextEditingController _cartaoCvvController = TextEditingController();

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _enderecoController.dispose();
    _observacoesController.dispose();
    _cartaoNumeroController.dispose();
    _cartaoValidadeController.dispose();
    _cartaoCvvController.dispose();
    super.dispose();
  }

  String _gerarCodigoPix(double totalFinal) {
    final valor = totalFinal.toStringAsFixed(2).replaceAll('.', ',');
    final referencia = DateTime.now().millisecondsSinceEpoch;
    return 'PIX Inter\nChave: 61608133311\nValor: R\$ $valor\nReferência: AVIGRO$referencia';
  }

  String _gerarPixPayload(double totalFinal) {
    final chave = '61608133311';
    final merchantName = 'Grupo Avigro';
    final merchantCity = 'SALVADOR';
    final amount = totalFinal.toStringAsFixed(2);

    String padded(String value) => value.length.toString().padLeft(2, '0');

    final payload = StringBuffer()
      ..write('000201')
      ..write('010212')
      ..write('26580014BR.GOV.BCB.PIX')
      ..write('01${padded(chave)}$chave')
      ..write('52040000')
      ..write('5303986')
      ..write('54${padded(amount)}$amount')
      ..write('5802BR')
      ..write('59${padded(merchantName)}$merchantName')
      ..write('60${padded(merchantCity)}$merchantCity')
      ..write('6304');

    final payloadString = payload.toString();
    final crc = _crc16(payloadString);
    return payloadString + crc;
  }

  String _crc16(String value) {
    int crc = 0xFFFF;
    final bytes = value.codeUnits;
    for (final b in bytes) {
      crc ^= (b << 8);
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) : (crc << 1);
        crc &= 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  bool _validarPagamento(BuildContext context, double totalFinal) {
    if (_formaPagamento == 'credito' || _formaPagamento == 'debito') {
      final cardNumber = _cartaoNumeroController.text.replaceAll(' ', '');
      final validade = _cartaoValidadeController.text.trim();
      final cvv = _cartaoCvvController.text.trim();

      if (cardNumber.length != 16 ||
          !RegExp(r'^[0-9]+$').hasMatch(cardNumber)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Informe um número de cartão válido com 16 dígitos.'),
          ),
        );
        return false;
      }

      if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(validade)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe a validade no formato MM/AA.')),
        );
        return false;
      }

      if ((cvv.length != 3 && cvv.length != 4) ||
          !RegExp(r'^[0-9]+$').hasMatch(cvv)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Informe o CVV do cartão com 3 ou 4 dígitos.'),
          ),
        );
        return false;
      }
    }
    return true;
  }

  Future<void> _abrirWhatsApp(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri(
      scheme: 'https',
      host: 'wa.me',
      path: '5598992513797',
      queryParameters: {
        'text': 'Olá Grupo Avigro. Preciso de ajuda com meu pedido.',
      },
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')),
      );
    }
  }

  Future<void> _finalizarPedido(BuildContext context, double totalFinal) async {
    if (_nomeController.text.isEmpty || _telefoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, preencha nome e telefone')),
      );
      return;
    }

    if (_tipoEntrega == 'entrega' && _enderecoController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha o endereço de entrega'),
        ),
      );
      return;
    }

    if (usuarioLogado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Faça login para finalizar o pedido.')),
      );
      return;
    }

    if (!_validarPagamento(context, totalFinal)) {
      return;
    }

    final itensPedido = carrinho.items.map((item) {
      return PedidoItem(
        produtoId: item.produto.id ?? '',
        nome: item.produto.nome,
        imagem: item.produto.imagem,
        preco: item.produto.preco,
        quantidade: item.quantidade,
      );
    }).toList();

    final cartaoNumero = _cartaoNumeroController.text.replaceAll(' ', '');
    final cartaoMascarado = cartaoNumero.length >= 4
        ? '**** **** **** ${cartaoNumero.substring(cartaoNumero.length - 4)}'
        : '';

    final pedido = Pedido(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      usuarioEmail: usuarioLogado!,
      itens: itensPedido,
      subtotal: carrinho.getTotal(),
      taxaEntrega: _tipoEntrega == 'entrega' ? taxaEntrega : 0.0,
      total: totalFinal,
      tipoEntrega: _tipoEntrega,
      formaPagamento: _formaPagamento,
      endereco: _enderecoController.text.trim(),
      observacoes: _observacoesController.text.trim(),
      cartaoMascarado: _formaPagamento == 'pix' ? '' : cartaoMascarado,
      criadoEm: DateTime.now(),
      status: PedidoStatus.recebido,
      motivoSolicitacao: null,
      recebidoPeloCliente: false,
    );

    try {
      final pedidoRef = await FirebaseFirestore.instance
          .collection('pedidos')
          .add({
            'nomeCliente': _nomeController.text.trim().isNotEmpty
                ? _nomeController.text.trim()
                : usuarioLogado!.split('@').first,
            'emailCliente': usuarioLogado!,
            'telefoneCliente': _telefoneController.text.trim(),
            'status': 'recebido',
            'total': totalFinal,
            'subtotal': carrinho.getTotal(),
            'taxaEntrega': _tipoEntrega == 'entrega' ? taxaEntrega : 0.0,
            'tipoEntrega': _tipoEntrega,
            'formaPagamento': _formaPagamento,
            'endereco': _enderecoController.text.trim(),
            'observacoes': _observacoesController.text.trim(),
            'cartaoMascarado': _formaPagamento == 'pix' ? '' : cartaoMascarado,
            'usuarioEmail': usuarioLogado!,
            'recebidoPeloCliente': false,
            'timestamp': FieldValue.serverTimestamp(),
            'itens': itensPedido
                .map(
                  (item) => {
                    'produtoId': item.produtoId,
                    'nome': item.nome,
                    'imagem': item.imagem,
                    'preco': item.preco,
                    'quantidade': item.quantidade,
                  },
                )
                .toList(),
          });

      final pedidoComId = pedido.copyWith(id: pedidoRef.id);
      pedidosPorUsuario
          .putIfAbsent(usuarioLogado!, () => [])
          .insert(0, pedidoComId);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Falha ao registrar pedido: $e')));
      return;
    }

    final pixCodigo = _formaPagamento == 'pix'
        ? _gerarCodigoPix(totalFinal)
        : null;
    final metodoTexto = _formaPagamento == 'pix'
        ? 'PIX'
        : _formaPagamento == 'credito'
        ? 'Cartão de Crédito'
        : 'Cartão de Débito';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pedido Confirmado!'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seu pedido de R\$ ${totalFinal.toStringAsFixed(2).replaceAll('.', ',')} foi registrado com sucesso!\n\n'
                'Tipo: ${_tipoEntrega == 'retirada' ? 'Retirada no local' : 'Entrega'}\n'
                'Pagamento: $metodoTexto\n\n',
              ),
              if (pixCodigo != null) ...[
                const Text(
                  'Use este código para pagar via PIX:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pixCodigo,
                    style: const TextStyle(fontSize: 14, color: Colors.black),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Chave PIX: 61608133311 (Banco Inter)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Copie o código acima e cole no seu app do banco para efetuar o pagamento.',
                ),
              ] else ...[
                const Text(
                  'Insira os dados do cartão e aguarde a confirmação do pagamento no app.',
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                carrinho.limpar();
                _cartaoNumeroController.clear();
                _cartaoValidadeController.clear();
                _cartaoCvvController.clear();
                Navigator.of(
                  context,
                  rootNavigator: true,
                ).pushReplacementNamed('/pedidos');
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Cores.vermelho,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Cores.branco),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Carrinho',
          style: TextStyle(color: Cores.branco, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListenableBuilder(
        listenable: carrinho,
        builder: (context, _) {
          final itens = carrinho.items;
          final total = carrinho.getTotal();
          final taxa = _tipoEntrega == 'entrega' ? taxaEntrega : 0.0;
          final totalFinal = total + taxa;

          if (itens.isEmpty) {
            return _buildEmptyState(context);
          }

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Itens do Pedido'),
                    ...itens.map((item) => _buildItemCard(item)),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Dados do Cliente'),
                    _buildDadosCliente(),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Tipo de Entrega'),
                    _buildTipoEntrega(),
                    const SizedBox(height: 16),
                    if (_tipoEntrega == 'entrega') ...[
                      _buildSectionTitle('Endereço de Entrega'),
                      _buildEnderecoEntrega(),
                      const SizedBox(height: 16),
                    ],
                    _buildSectionTitle('Forma de Pagamento'),
                    _buildFormaPagamento(),
                    const SizedBox(height: 16),
                    if (_formaPagamento == 'pix') ...[
                      _buildSectionTitle('PIX'),
                      _buildPixInfo(totalFinal),
                      const SizedBox(height: 16),
                    ] else ...[
                      _buildSectionTitle('Dados do Cartão'),
                      _buildCartaoInfo(),
                      const SizedBox(height: 16),
                    ],
                    _buildSectionTitle('Precisa de ajuda?'),
                    _buildWhatsAppCard(),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Observações'),
                    _buildObservacoes(),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Resumo do Pedido'),
                    _buildResumoCard(total, totalFinal),
                    const SizedBox(height: 140), // Espaço para o botão fixo
                  ],
                ),
              ),
              _buildBotaoFinalizar(context, totalFinal),
            ],
          );
        },
      ),
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 3),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              size: 100,
              color: Cores.cinza,
            ),
            const SizedBox(height: 20),
            const Text(
              'Carrinho vazio',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Adicione produtos frescos e os melhores do Recôncavo Baiano.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Cores.cinza),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/produtos'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Cores.vermelho,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                'Ver Produtos',
                style: TextStyle(
                  color: Cores.branco,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWhiteCard(BuildContext context, {required Widget child}) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DefaultTextStyle(
        style: TextStyle(color: colors.onSurface),
        child: child,
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: colors.onSurface,
        ),
      ),
    );
  }

  Widget _buildItemCard(ItemCarrinho item) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(16),
            ),
            child: item.produto.imagem.startsWith('http')
                ? Image.network(
                    item.produto.imagem,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  )
                : Image.asset(
                    item.produto.imagem,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: DefaultTextStyle(
                style: TextStyle(color: colors.onSurface),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.produto.nome,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: colors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: () =>
                              carrinho.removerTudo(item.produto.id ?? ''),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Cores.vermelho,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'R\$ ${item.produto.preco.toStringAsFixed(2).replaceAll('.', ',')} / un',
                      style: TextStyle(fontSize: 12, color: colors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.grey.shade800
                                : Cores.cinzaClaro,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              _qtdButton(
                                Icons.remove,
                                () => carrinho.remover(item.produto.id ?? ''),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  '${item.quantidade}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              _qtdButton(
                                Icons.add,
                                () => carrinho.adicionar(item.produto),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'R\$ ${(item.produto.preco * item.quantidade).toStringAsFixed(2).replaceAll('.', ',')}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Cores.vermelho,
                            ),
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qtdButton(IconData icon, VoidCallback onPressed) {
    return IconButton(
      icon: Icon(icon, size: 18, color: Cores.vermelho),
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: EdgeInsets.zero,
    );
  }

  Widget _buildResumoCard(double subtotal, double total) {
    final colors = Theme.of(context).colorScheme;
    final taxa = _tipoEntrega == 'entrega' ? taxaEntrega : 0.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _resumoRow(
            'Subtotal',
            'R\$ ${subtotal.toStringAsFixed(2).replaceAll('.', ',')}',
          ),
          if (taxa > 0) ...[
            const SizedBox(height: 8),
            _resumoRow(
              'Taxa de entrega',
              'R\$ ${taxa.toStringAsFixed(2).replaceAll('.', ',')}',
            ),
          ],
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              Text(
                'R\$ ${total.toStringAsFixed(2).replaceAll('.', ',')}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Cores.vermelho,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resumoRow(String label, String value) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: colors.onSurface, fontSize: 14),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: TextStyle(fontSize: 14, color: colors.onSurface),
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildDadosCliente() {
    final colors = Theme.of(context).colorScheme;
    return _buildWhiteCard(
      context,
      child: Column(
        children: [
          TextField(
            controller: _nomeController,
            decoration: InputDecoration(
              labelText: 'Nome completo *',
              labelStyle: TextStyle(color: colors.onSurface),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _telefoneController,
            decoration: InputDecoration(
              labelText: 'Telefone *',
              labelStyle: TextStyle(color: colors.onSurface),
              border: const OutlineInputBorder(),
            ),
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
    );
  }

  Widget _buildTipoEntrega() {
    return _buildWhiteCard(
      context,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: RadioListTile<String>(
                  title: Text(
                    'Retirada no local',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Grátis - Retire no estabelecimento',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withAlpha((0.75 * 255).round()),
                    ),
                  ),
                  value: 'retirada',
                  groupValue: _tipoEntrega,
                  onChanged: (value) => setState(() => _tipoEntrega = value!),
                  activeColor: Cores.vermelho,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: RadioListTile<String>(
                  title: const Text('Entrega'),
                  subtitle: Text(
                    'Taxa: R\$ ${taxaEntrega.toStringAsFixed(2).replaceAll('.', ',')}',
                  ),
                  value: 'entrega',
                  groupValue: _tipoEntrega,
                  onChanged: (value) => setState(() => _tipoEntrega = value!),
                  activeColor: Cores.vermelho,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEnderecoEntrega() {
    final colors = Theme.of(context).colorScheme;
    return _buildWhiteCard(
      context,
      child: TextField(
        controller: _enderecoController,
        decoration: InputDecoration(
          labelText: 'Endereço completo *',
          labelStyle: TextStyle(color: colors.onSurface),
          hintText: 'Rua, número, bairro, cidade',
          hintStyle: TextStyle(
            color: colors.onSurface.withAlpha((0.65 * 255).round()),
          ),
          border: const OutlineInputBorder(),
        ),
        maxLines: 3,
      ),
    );
  }

  Widget _buildObservacoes() {
    final colors = Theme.of(context).colorScheme;
    return _buildWhiteCard(
      context,
      child: TextField(
        controller: _observacoesController,
        decoration: InputDecoration(
          labelText: 'Observações (opcional)',
          labelStyle: TextStyle(color: colors.onSurface),
          hintText: 'Ex: Sem cebola, bem passado, etc.',
          hintStyle: TextStyle(
            color: colors.onSurface.withAlpha((0.65 * 255).round()),
          ),
          border: const OutlineInputBorder(),
        ),
        maxLines: 2,
      ),
    );
  }

  Widget _buildWhatsAppCard() {
    return _buildWhiteCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Precisa de ajuda?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text('Clique abaixo para falar com nosso time pelo WhatsApp.'),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => _abrirWhatsApp(context),
            icon: const Icon(Icons.chat, size: 18, color: Colors.white),
            label: const Text(
              'Contato WhatsApp',
              style: TextStyle(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormaPagamento() {
    return _buildWhiteCard(
      context,
      child: Column(
        children: [
          RadioListTile<String>(
            title: const Text('PIX'),
            subtitle: const Text('Use a chave 61608133311 no Banco Inter'),
            value: 'pix',
            groupValue: _formaPagamento,
            onChanged: (value) => setState(() => _formaPagamento = value!),
            activeColor: Cores.vermelho,
          ),
          RadioListTile<String>(
            title: const Text('Cartão de Crédito'),
            subtitle: const Text('Pagável com cartão de crédito'),
            value: 'credito',
            groupValue: _formaPagamento,
            onChanged: (value) => setState(() => _formaPagamento = value!),
            activeColor: Cores.vermelho,
          ),
          RadioListTile<String>(
            title: const Text('Cartão de Débito'),
            subtitle: const Text('Pagável com cartão de débito'),
            value: 'debito',
            groupValue: _formaPagamento,
            onChanged: (value) => setState(() => _formaPagamento = value!),
            activeColor: Cores.vermelho,
          ),
        ],
      ),
    );
  }

  Widget _buildPixInfo(double totalFinal) {
    final colors = Theme.of(context).colorScheme;
    final codigo = _gerarCodigoPix(totalFinal);
    final payload = _gerarPixPayload(totalFinal);
    return _buildWhiteCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chave PIX: 61608133311',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Banco: Inter',
            style: TextStyle(
              color: colors.onSurface.withAlpha((0.75 * 255).round()),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Valor: R\$ ${totalFinal.toStringAsFixed(2).replaceAll('.', ',')}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: payload,
                version: QrVersions.auto,
                size: 190,
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Código PIX para copiar:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              codigo,
              style: TextStyle(fontSize: 14, color: colors.onSurface),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: codigo));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Código PIX copiado para a área de transferência',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 18, color: Colors.white),
            label: const Text(
              'Copiar código PIX',
              style: TextStyle(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Cores.vermelho,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartaoInfo() {
    final colors = Theme.of(context).colorScheme;
    return _buildWhiteCard(
      context,
      child: Column(
        children: [
          TextField(
            controller: _cartaoNumeroController,
            decoration: InputDecoration(
              labelText: 'Número do cartão',
              labelStyle: TextStyle(color: colors.onSurface),
              border: const OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cartaoValidadeController,
                  decoration: InputDecoration(
                    labelText: 'Validade',
                    hintText: 'MM/AA',
                    labelStyle: TextStyle(color: colors.onSurface),
                    hintStyle: TextStyle(
                      color: colors.onSurface.withAlpha((0.65 * 255).round()),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.datetime,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _cartaoCvvController,
                  decoration: InputDecoration(
                    labelText: 'CVV',
                    labelStyle: TextStyle(color: colors.onSurface),
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Os dados do cartão são usados apenas para simular a forma de pagamento no app.',
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurface.withAlpha((0.7 * 255).round()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBotaoFinalizar(BuildContext context, double totalFinal) {
    final colors = Theme.of(context).colorScheme;
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white12
                  : Colors.grey.shade300,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total',
                  style: TextStyle(color: colors.onSurface, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  'R\$ ${totalFinal.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: () => _finalizarPedido(context, totalFinal),
              icon: const Text(
                'Finalizar Pedido',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Cores.branco,
                ),
              ),
              label: const Icon(Icons.check_circle, color: Cores.branco),
              style: ElevatedButton.styleFrom(
                backgroundColor: Cores.verde,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return BottomNavigationBar(
      selectedItemColor: Cores.vermelho,
      unselectedItemColor: Cores.cinza,
      currentIndex: 3,
      type: BottomNavigationBarType.fixed,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      onTap: (index) {
        if (index == 0) Navigator.pushReplacementNamed(context, '/home');
        if (index == 1) Navigator.pushReplacementNamed(context, '/produtos');
        if (index == 2) Navigator.pushReplacementNamed(context, '/pedidos');
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
        BottomNavigationBarItem(icon: Icon(Icons.grid_view), label: 'Produtos'),
        BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Pedidos'),
        BottomNavigationBarItem(
          icon: Icon(Icons.shopping_cart),
          label: 'Carrinho',
        ),
      ],
    );
  }
}
