import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Para formatar a data de forma bonita

class AdminPedidosPage extends StatefulWidget {
  const AdminPedidosPage({super.key});

  @override
  State<AdminPedidosPage> createState() => _AdminPedidosPageState();
}

class _AdminPedidosPageState extends State<AdminPedidosPage> {
  final CollectionReference _pedidosCollection = FirebaseFirestore.instance
      .collection('pedidos');

  // Cores profissionais para cada tipo de status de pedido
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pendente':
        return Colors.orange;
      case 'preparando':
        return Colors.blue;
      case 'saiu para entrega':
        return Colors.purple;
      case 'entregue':
        return Colors.green;
      case 'cancelado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Atualiza o status do pedido direto no Firestore
  Future<void> _atualizarStatus(String pedidoId, String novoStatus) async {
    try {
      await _pedidosCollection.doc(pedidoId).update({'status': novoStatus});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pedido atualizado para: $novoStatus')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao atualizar status: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFFC41E3A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Gerenciamento de Pedidos',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Ordena os pedidos mais recentes para aparecerem no topo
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
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.assignment_late_outlined,
                    size: 64,
                    color: isDarkMode ? Colors.grey[400] : Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhum pedido realizado ainda.',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDarkMode ? Colors.grey[300] : Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          final pedidosDocs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12.0),
            itemCount: pedidosDocs.length,
            itemBuilder: (context, index) {
              final doc = pedidosDocs[index];
              final dados = doc.data() as Map<String, dynamic>;

              // Tratamento seguro dos dados vindos do Firebase
              final String clienteNome =
                  dados['nomeCliente'] ??
                  dados['emailCliente'] ??
                  'Cliente Anônimo';
              final double total =
                  double.tryParse(dados['total'].toString()) ?? 0.0;
              final String statusAtual = dados['status'] ?? 'Pendente';
              final List<dynamic> itens = dados['itens'] ?? [];

              // Formatação de data amigável
              String dataFormatada = '';
              if (dados['timestamp'] != null) {
                DateTime dt = (dados['timestamp'] as Timestamp).toDate();
                dataFormatada = DateFormat('dd/MM/yyyy • HH:mm').format(dt);
              }

              final String? motivoCancelamento = dados['motivoSolicitacao']
                  ?.toString();

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isDarkMode ? Colors.grey[700]! : Colors.grey[200]!,
                  ),
                ),
                child: ExpansionTile(
                  trailing: statusAtual.toLowerCase() == 'recebido'
                      ? const SizedBox.shrink()
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(
                              statusAtual,
                            ).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusAtual.toUpperCase(),
                            style: TextStyle(
                              color: _getStatusColor(statusAtual),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                  title: Text(
                    clienteNome,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    'Total: R\$ ${total.toStringAsFixed(2)}\n$dataFormatada',
                    style: TextStyle(
                      height: 1.4,
                      color: isDarkMode ? Colors.grey[400] : Colors.black54,
                    ),
                  ),
                  children: [
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Itens do Pedido:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),

                          if (statusAtual.toLowerCase() == 'cancelado') ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.red.withOpacity(0.3),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pedido cancelado pelo cliente',
                                    style: TextStyle(
                                      color: Colors.red[700],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (motivoCancelamento != null &&
                                      motivoCancelamento.trim().isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      'Motivo: $motivoCancelamento',
                                      style: TextStyle(color: Colors.red[800]),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Lista interna de itens comprados
                          ...itens.map((item) {
                            final itemMap = item as Map<String, dynamic>;
                            final String nomeProd =
                                itemMap['nome'] ?? 'Produto';
                            final int qtd = itemMap['quantidade'] ?? 1;
                            final double precoUn =
                                double.tryParse(itemMap['preco'].toString()) ??
                                0.0;

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4.0,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '$qtd x $nomeProd',
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                  Text(
                                    'R\$ ${(precoUn * qtd).toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                          const SizedBox(height: 16),
                          Text(
                            'Alterar Status do Pedido:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isDarkMode ? Colors.white : Colors.black87,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Fileira de botões rápidos para mudar o status do pedido
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children:
                                  [
                                    'Pendente',
                                    'Preparando',
                                    'Saiu para Entrega',
                                    'Entregue',
                                  ].map((statusOption) {
                                    bool isSelected =
                                        statusAtual.toLowerCase() ==
                                        statusOption.toLowerCase();
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        right: 8.0,
                                      ),
                                      child: ChoiceChip(
                                        label: Text(statusOption),
                                        selected: isSelected,
                                        selectedColor: _getStatusColor(
                                          statusOption,
                                        ).withOpacity(0.2),
                                        labelStyle: TextStyle(
                                          color: isSelected
                                              ? _getStatusColor(statusOption)
                                              : (isDarkMode
                                                    ? Colors.white
                                                    : Colors.black87),
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                        onSelected: (bool selected) {
                                          if (selected && !isSelected) {
                                            _atualizarStatus(
                                              doc.id,
                                              statusOption,
                                            );
                                          }
                                        },
                                      ),
                                    );
                                  }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
