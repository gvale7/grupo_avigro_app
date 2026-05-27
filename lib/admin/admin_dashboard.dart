import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:grupo_avigro_2/pages/produtos_controller.dart'
    show ProdutosController;
import '../models/produto.dart';
// Importe aqui a tela de formulário que geramos no passo anterior:
import 'admin_form_page.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final CollectionReference _produtosCollection = FirebaseFirestore.instance
      .collection('produtos');
  final ProdutosController controller = ProdutosController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: _handleBack,
        ),
        backgroundColor: const Color(0xFFC41E3A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Painel Administrativo',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Novo Produto',
            onPressed: () => _abrirFormulario(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- SEÇÃO 1: INDICADORES RÁPIDOS (CARDS) ---
            _buildMetricsGrid(),
            const SizedBox(height: 24),

            // --- SEÇÃO 2: ÁREA DOS GRÁFICOS ---
            const Text(
              'Análise de Catálogo',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _buildGraphicsPlaceholder(),
            const SizedBox(height: 24),

            // --- SEÇÃO 3: GERENCIAMENTO DE PRODUTOS ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Produtos Cadastrados',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _abrirFormulario(),
                  icon: const Icon(Icons.add, color: Color(0xFFC41E3A)),
                  label: const Text(
                    'Cadastrar',
                    style: TextStyle(color: Color(0xFFC41E3A)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildProdutosListStream(),
          ],
        ),
      ),
    );
  }

  // --- MÉTODOS AUXILIARES DE INTERFACE (UI) ---

  // Cards de Métricas profissionais no topo
  Widget _buildMetricsGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: _produtosCollection.snapshots(),
      builder: (context, snapshot) {
        int totalProdutos = snapshot.hasData ? snapshot.data!.docs.length : 0;

        final totalCategorias = controller.categorias
            .where((categoria) => categoria.toLowerCase() != 'todos')
            .length;

        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.1,
          children: [
            _buildMetricCard(
              'Total de Itens',
              totalProdutos.toString(),
              Icons.inventory_2,
              Colors.blue,
            ),
            _buildMetricCard(
              'Categorias',
              totalCategorias.toString(),
              Icons.category,
              Colors.orange,
            ),
          ],
        );
      },
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.7),
                    fontSize: 13,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Espaço reservado profissional para os seus Gráficos (Ex: fl_chart)
  Widget _buildGraphicsPlaceholder() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Distribuição por Categoria',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(height: 300, child: _buildPieChart()),
          ],
        ),
      ),
    );
  }

  // Gráfico de Pizza com dados reais dos produtos
  Widget _buildPieChart() {
    return StreamBuilder<QuerySnapshot>(
      stream: _produtosCollection.snapshots(),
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
                Icon(Icons.pie_chart, size: 48, color: Colors.grey[300]),
                const SizedBox(height: 8),
                Text(
                  'Nenhum produto para exibir',
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ],
            ),
          );
        }

        // Contar produtos por categoria
        final Map<String, int> categoriasCount = {};
        for (var doc in snapshot.data!.docs) {
          final dados = doc.data() as Map<String, dynamic>;
          final categoria = dados['categoria']?.toString() ?? 'Sem categoria';
          categoriasCount[categoria] = (categoriasCount[categoria] ?? 0) + 1;
        }

        // Remover 'Sem categoria' se vazio e pegar apenas as com produtos
        categoriasCount.removeWhere(
          (key, value) => key == 'Sem categoria' && value == 0,
        );

        if (categoriasCount.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.pie_chart, size: 48, color: Colors.grey[300]),
                const SizedBox(height: 8),
                Text(
                  'Nenhuma categoria com produtos',
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ],
            ),
          );
        }

        // Cores para o gráfico
        final cores = [
          const Color(0xFFC41E3A),
          Colors.blue,
          Colors.orange,
          Colors.green,
          Colors.purple,
          Colors.teal,
          Colors.pink,
          Colors.indigo,
        ];

        // Criar dados do gráfico de pizza
        final List<PieChartSectionData> sections = [];
        int colorIndex = 0;

        categoriasCount.forEach((categoria, count) {
          sections.add(
            PieChartSectionData(
              color: cores[colorIndex % cores.length],
              value: count.toDouble(),
              title: '$count',
              radius: 80,
              titleStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          );
          colorIndex++;
        });

        return Column(
          children: [
            Expanded(
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 0,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Legenda das categorias
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: List.generate(categoriasCount.length, (index) {
                final categoria = categoriasCount.keys.elementAt(index);
                final count = categoriasCount[categoria];
                final cor = cores[index % cores.length];

                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: cor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$categoria ($count)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        );
      },
    );
  }

  // Listagem Realtime dos produtos com ações de Edit/Delete
  Widget _buildProdutosListStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: _produtosCollection.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFC41E3A)),
          );
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: Text('Nenhum produto cadastrado.')),
            ),
          );
        }

        final docs = snapshot.data!.docs;

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = docs[index];
            final dados = doc.data() as Map<String, dynamic>;

            final produto = Produto(
              id: doc.id,
              nome: dados['nome']?.toString() ?? '',
              preco: double.tryParse(dados['preco']?.toString() ?? '0') ?? 0.0,
              descricao: dados['descricao']?.toString() ?? '',
              categoria: dados['categoria']?.toString() ?? '',
              imagem: dados['imagem']?.toString() ?? '',
              ativo: dados['ativo'] as bool? ?? true,
            );

            return Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: ListTile(
                leading: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: Theme.of(context).dividerColor.withOpacity(0.08),
                  ),
                  child: produto.imagem.startsWith('http')
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            produto.imagem,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Icon(Icons.image, color: Colors.grey),
                ),
                title: Text(
                  produto.nome,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${produto.categoria} • R\$ ${produto.preco.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Color(0xFFC41E3A),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.edit,
                        color: Colors.blue,
                        size: 22,
                      ),
                      onPressed: () => _abrirFormulario(produto: produto),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                        size: 22,
                      ),
                      onPressed: () => _confirmarDelecao(
                        produto.id.toString(),
                        produto.nome,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- LÓGICA DE NAVEGAÇÃO E DELEÇÃO ---

  // Abre a tela de cadastro/edição separada
  void _abrirFormulario({Produto? produto}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminFormPage(
          produto: produto,
        ), // Abre o formulário limpo ou em modo edição
      ),
    );
  }

  void _handleBack() {
    // Sempre vamos para a Home limpando a pilha — evita casos onde
    // `pop` não faz nada por conta de rotas removidas com pushReplacement.
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
  }

  void _confirmarDelecao(String id, String nome) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Produto'),
        content: Text('Deseja mesmo remover permanentemente "$nome"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await _produtosCollection.doc(id).delete();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Produto removido com sucesso!')),
              );
            },
            child: const Text('Deletar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
