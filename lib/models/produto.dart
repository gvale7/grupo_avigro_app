// Modelo de Produto
class Produto {
  final String? id; // <-- ISSO É OBRIGATÓRIO PARA EDITAR
  final String nome;
  final double preco;
  final String descricao;
  final String categoria;
  final String imagem;
  final bool ativo;

  Produto({
    this.id, // <-- Adicione aqui
    required this.nome,
    required this.preco,
    required this.descricao,
    required this.categoria,
    required this.imagem,
    this.ativo = true,
  });
}

// Dados simulados de produtos
final List<Produto> produtos = [
  Produto(
    id: '1',
    nome: 'Asa Temperada',
    descricao: 'Asa de frango temperada, pronta para grelhar ou assar.',
    preco: 35.90,
    imagem: 'assets/images/asa temperada produto.png',
    categoria: 'Processados',
    ativo: true,
  ),
  Produto(
    id: '2',
    nome: 'Coxa Temperada',
    descricao:
        'Coxa de frango temperada e congelada, prática para qualquer refeição.',
    preco: 38.90,
    imagem: 'assets/images/coxa temperada produto.png',
    categoria: 'Congelados Inteiros',
    ativo: true,
  ),
  Produto(
    id: '3',
    nome: 'Coxinha da Asa Temperada',
    descricao: 'Coxinha da asa temperada, ideal para petiscos e porções.',
    preco: 28.90,
    imagem: 'assets/images/coxinha da asa temperada produto.png',
    categoria: 'Processados',
    ativo: true,
  ),
  Produto(
    id: '4',
    nome: 'Filé de Peito Congelado',
    descricao: 'Filé de peito de frango congelado e pronto para preparar.',
    preco: 41.90,
    imagem: 'assets/images/filé de peito congelado produto.png',
    categoria: 'Cortes Congelados',
    ativo: true,
  ),
  Produto(
    id: '5',
    nome: 'Filezinho (Sassami) Temperado',
    descricao: 'Filezinho de frango temperado, macio e pronto para cozinhar.',
    preco: 35.90,
    imagem: 'assets/images/filezinho (sassami) temperado produto.png',
    categoria: 'Cortes Congelados',
    ativo: true,
  ),
  Produto(
    id: '6',
    nome: 'Frango a Passarinho',
    descricao: 'Frango a passarinho temperado, perfeito para fritar.',
    preco: 32.90,
    imagem: 'assets/images/frango a passarinho produto.png',
    categoria: 'Processados',
    ativo: true,
  ),
  Produto(
    id: '7',
    nome: 'Frango Temperado Congelado',
    descricao: 'Frango temperado congelado para preparar fácil e rápido.',
    preco: 39.90,
    imagem: 'assets/images/frango temperado congelado produto.png',
    categoria: 'Congelados Inteiros',
    ativo: true,
  ),
  Produto(
    id: '8',
    nome: 'Linguiça da Frango',
    descricao: 'Linguiça de frango temperada, saborosa e prática.',
    preco: 24.90,
    imagem: 'assets/images/linguiça da frango produto.png',
    categoria: 'Processados',
    ativo: true,
  ),
  Produto(
    id: '9',
    nome: 'Meio da Asa Temperado',
    descricao: 'Meio da asa temperado, ótimo para churrasco e porções.',
    preco: 29.90,
    imagem: 'assets/images/meio da asa temperado produto.png',
    categoria: 'Processados',
    ativo: true,
  ),
  Produto(
    id: '10',
    nome: 'Meio das Assas',
    descricao: 'Meio das asas congelado, ideal para assar ou fritar.',
    preco: 31.90,
    imagem: 'assets/images/meio das assas produto.png',
    categoria: 'Congelados Inteiros',
    ativo: true,
  ),
  Produto(
    id: '11',
    nome: 'Sobre Coxa Temperada',
    descricao: 'Sobrecoxa temperada, suculenta e prática para famílias.',
    preco: 36.90,
    imagem: 'assets/images/sobre coxa temperada produto.png',
    categoria: 'Congelados Inteiros',
    ativo: true,
  ),
];
