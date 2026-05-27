import 'package:flutter/material.dart';

class CompanyCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;

  const CompanyCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    const Color vermelhoAvigro = Color(0xFFC41E3A);
    const Color brancoFundo = Colors.white;

    return Container(
      // Aumentei a margem para dar mais imponência ao retângulo
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: brancoFundo.withOpacity(0.95),
        borderRadius: BorderRadius.circular(25), // Bordas um pouco mais arredondadas e modernas
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        // Padding generoso para o conteúdo não parecer apertado
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Círculo com Ícone levemente maior
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: vermelhoAvigro.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 32, // Ícone maior para harmonizar com o card
                color: vermelhoAvigro,
              ),
            ),
            const SizedBox(width: 20),
            // Textos com hierarquia clara
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18, // Título com mais destaque
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1A1A),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13.5, // Leve aumento na leitura
                      color: Colors.grey[800],
                      height: 1.3,
                      fontWeight: FontWeight.w400,
                    ),
                    softWrap: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<Widget> getCompanyCards() {
  return [
    const CompanyCard(
      title: 'Grupo Avigro',
      description: 'Frango fresco e qualidade garantida na sua mesa todos os dias.',
      icon: Icons.restaurant,
    ),
    const CompanyCard(
      title: 'Segurança Total',
      description: 'Processos rigorosos de higiene para levar o melhor até você.',
      icon: Icons.verified_user,
    ),
    const CompanyCard(
      title: 'Entrega Expressa',
      description: 'Logística rápida para garantir o frescor dos nossos produtos.',
      icon: Icons.local_shipping,
    ),
  ];
}