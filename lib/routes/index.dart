import 'dart:math';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../pages/carrinho.dart';
import '../pages/session.dart';

// Cores do tema
class Cores {
  static const vermelho = Color(0xFFC41E3A);
  static const vermelhoEscuro = Color(0xFF8B0000);
  static const amarelo = Color(0xFFFFD700);
  static const amareloClaro = Color(0xFFFFF8DC);
  static const branco = Color(0xFFFFFFFF);
  static const cinzaClaro = Color(0xFFF5F5F5);
  static const cinza = Color(0xFF666666);
  static const preto = Color(0xFF1A1A1A);
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  static const List<Map<String, String>> _galeriaItems = [
    {
      'asset': 'assets/images/imagem 1 da galeria.jpg',
      'title': 'Primeiro abatedouro de aves do estado da Bahia',
      'description': '',
    },
    {
      'asset': 'assets/images/imagem 2 da galeria.jpg',
      'title': 'Mais de 68 anos de história e tradição',
      'description': '',
    },
    {
      'asset': 'assets/images/imagem 3 da galeria.jpg',
      'title': 'Assas de frango deliciosas',
      'description': '',
    },
    {
      'asset': 'assets/images/imagem 4 da galeria.jpg',
      'title': 'Variados produtos avícolas de qualidade',
      'description': '',
    },
    {
      'asset': 'assets/images/imagem 5 da galeria.jpg',
      'title': 'Nossos funcionários dedicados e apaixonados pelo que fazem',
      'description': '',
    },
    {
      'asset': 'assets/images/imagem 6 da galeria.jpg',
      'title': 'Nossa festa de São João',
      'description': '',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.background,
      // Header customizado
      appBar: AppBar(
        backgroundColor: Cores.amarelo,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo_avigro.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Grupo Avigro',
                    style: const TextStyle(
                      color: Cores.preto,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Frango de qualidade',
                    style: const TextStyle(
                      color: Cores.vermelhoEscuro,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.account_circle,
              color: Cores.preto,
              size: 26,
            ),
            tooltip: 'Minha conta',
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
          IconButton(
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
              color: Cores.preto,
              size: 26,
            ),
            tooltip: Theme.of(context).brightness == Brightness.dark
                ? 'Modo claro'
                : 'Modo escuro',
            onPressed: onToggleTheme,
          ),
          ListenableBuilder(
            listenable: carrinho,
            builder: (context, child) {
              final qtd = carrinho.getQuantidadeTotal();
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.shopping_cart,
                      color: Cores.preto,
                      size: 26,
                    ),
                    onPressed: () => Navigator.pushNamed(context, '/checkout'),
                  ),
                  if (qtd > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Cores.vermelho,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          '$qtd',
                          style: const TextStyle(
                            color: Cores.branco,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Logo do Grupo Avigro
            _buildLogoSection(context),

            // Seção de Imagens
            _buildSectionHeader('Galeria', context),
            _buildGaleriaSection(context),

            // Banner Principal
            _buildBanner(context),

            // Categorias (comentado para opcional)
            // _buildSectionHeader('Categorias', context),
            // _buildCategorias(),

            // Destaques (comentado para opcional)
            // _buildSectionHeader('Destaques', context, showVerTodos: true),
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 16),
            //   child: Column(
            //     children: produtosDestaque.map((p) => _buildProdutoCard(p)).toList(),
            //   ),
            // ),

            // Info Section
            _buildInfoSection(context),
            _buildContatoSection(context),
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildLogoSection(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final sectionHeight = min(screenWidth * 0.9, 320.0);

    return SizedBox(
      width: double.infinity,
      height: sectionHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/background_app.jpg', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.45)),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: Image.asset(
                      'assets/images/logo_avigro.png',
                      width: sectionHeight * 0.6,
                      height: sectionHeight * 0.6,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Grupo Avigro',
                    style: TextStyle(
                      color: Cores.branco,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Frango de qualidade',
                    style: TextStyle(
                      color: Cores.amarelo,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGaleriaSection(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, top: 0, bottom: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.95,
        ),
        itemCount: _galeriaItems.length,
        itemBuilder: (context, index) {
          final item = _galeriaItems[index];
          return GestureDetector(
            onTap: () => _showImagePreview(context, item),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: colors.surface,
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 4),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(item['asset']!, fit: BoxFit.cover),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.6),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(12),
                            bottomRight: Radius.circular(12),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title']!,
                              style: const TextStyle(
                                color: Cores.branco,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item['description']!,
                              style: const TextStyle(
                                color: Cores.branco,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showImagePreview(BuildContext context, Map<String, String> item) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final theme = Theme.of(context);
              final colors = theme.colorScheme;
              final maxDialogHeight = min(constraints.maxHeight * 0.85, 560.0);
              final maxDialogWidth = min(constraints.maxWidth * 0.95, 760.0);
              return ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxDialogWidth),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        color: theme.brightness == Brightness.dark
                            ? colors.surface
                            : Colors.white,
                        constraints: BoxConstraints(
                          maxHeight: maxDialogHeight * 0.66,
                        ),
                        child: InteractiveViewer(
                          minScale: 1,
                          maxScale: 5,
                          child: SizedBox(
                            width: double.infinity,
                            height: maxDialogHeight * 0.66,
                            child: Image.asset(
                              item['asset']!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            item['title']!,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item['description']!,
                            style: TextStyle(
                              fontSize: 14,
                              color: colors.onSurface.withOpacity(0.8),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Fechar',
                        style: TextStyle(
                          color: Cores.vermelho,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBanner(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Cores.vermelho,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -20,
            bottom: -20,
            child: Icon(Icons.fastfood, size: 100, color: Colors.white12),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bem-vindo!',
                style: TextStyle(
                  color: colors.onPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Olá',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Os melhores produtos avícolas frescos e de qualidade',
                style: TextStyle(color: colors.onPrimary, fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/produtos'),
                icon: const Icon(
                  Icons.arrow_forward,
                  size: 18,
                  color: Cores.vermelho,
                ),
                label: const Text(
                  'Ver Produtos',
                  style: TextStyle(
                    color: Cores.vermelho,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    BuildContext context, {
    bool showVerTodos = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: colors.onBackground,
            ),
          ),
          if (showVerTodos)
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/produtos'),
              child: Text(
                'Ver todos',
                style: TextStyle(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context) {
    final cardWidth = min((MediaQuery.of(context).size.width - 56) / 2, 180.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: cardWidth,
            child: _infoCard(
              context,
              Icons.access_time,
              'Entrega Rápida',
              '30-45 min',
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _infoCard(
              context,
              Icons.star,
              'Qualidade',
              'Produtos frescos',
              iconColor: Cores.amarelo,
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _infoCard(
              context,
              Icons.credit_card,
              'Pagamento',
              'Fácil e seguro',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirWhatsApp(BuildContext context) async {
    final uri = Uri(
      scheme: 'https',
      host: 'wa.me',
      path: whatsappPhoneNumber,
      queryParameters: {
        'text': 'Olá Grupo Avigro. Preciso de ajuda com meu pedido.',
      },
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')),
      );
    }
  }

  Widget _buildContatoSection(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Entre em contato pelo WhatsApp',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Dúvidas sobre pedidos, entrega ou pagamento? Mande uma mensagem agora mesmo.',
            style: TextStyle(color: colors.onSurface),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _abrirWhatsApp(context),
            icon: const Icon(Icons.chat, color: Colors.white),
            label: const Text(
              'WhatsApp: 98 99251-3797',
              style: TextStyle(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle, {
    Color iconColor = Cores.vermelho,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 9,
              color: colors.onSurface.withOpacity(0.75),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return AppBottomNavigationBar(currentIndex: 0);
  }
}

// Reusable BottomNavigationBar used across the app so it stays consistent
class AppBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  const AppBottomNavigationBar({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      backgroundColor: Cores.amarelo,
      selectedItemColor: Cores.preto,
      unselectedItemColor: Cores.preto.withOpacity(0.65),
      currentIndex: currentIndex,
      onTap: (index) {
        if (index == currentIndex) return;
        if (index == 0) Navigator.pushReplacementNamed(context, '/home');
        if (index == 1) Navigator.pushReplacementNamed(context, '/produtos');
        if (index == 2) Navigator.pushReplacementNamed(context, '/pedidos');
        if (index == 3) Navigator.pushReplacementNamed(context, '/checkout');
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
