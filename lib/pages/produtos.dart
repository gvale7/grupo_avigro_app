import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // IMPORTANTE: Adicionado para pegar o usuário logado
import 'package:grupo_avigro_2/admin/admin_dashboard.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'produtos_controller.dart';
import 'package:grupo_avigro_2/routes/index.dart' show AppBottomNavigationBar;
import 'carrinho.dart';
import '../models/produto.dart';

class ProdutosPage extends StatefulWidget {
  const ProdutosPage({super.key});

  @override
  State<ProdutosPage> createState() => _ProdutosPageState();
}

class _ProdutosPageState extends State<ProdutosPage> {
  final ProdutosController controller = ProdutosController();
  final TextEditingController _searchController = TextEditingController();
  final CollectionReference _produtosCollection = FirebaseFirestore.instance
      .collection('produtos');

  // Controle de estado para permissão administrativa
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    controller.addListener(() => setState(() {}));
    _verificarSeEAdmin(); // Verifica o perfil ao iniciar a tela
  }

  @override
  void dispose() {
    controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // --- VERIFICAÇÃO DE PERFIL ADMIN ---
  Future<void> _verificarSeEAdmin() async {
    try {
      final User? usuarioLogado = FirebaseAuth.instance.currentUser;
      if (usuarioLogado != null) {
        // Busca o documento do usuário logado na sua coleção de usuários
        final doc = await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(usuarioLogado.uid)
            .get();

        if (doc.exists && doc.data() != null) {
          final dados = doc.data()!;
          setState(() {
            // Adapte aqui baseado no seu banco: se usa 'role' == 'admin' ou um booleano 'isAdmin'
            _isAdmin = dados['role'] == 'admin' || (dados['isAdmin'] == true);
          });
        }
      }
    } catch (e) {
      debugPrint('Erro ao verificar papel de admin: $e');
    }
  }

  // --- CRUD FIRESTORE ---

  Future<void> _salvarProduto({
    String? id,
    required Map<String, dynamic> dados,
  }) async {
    try {
      if (id == null) {
        await _produtosCollection.add(dados);
        _mostrarSnackBar('Produto cadastrado com sucesso!');
      } else {
        await _produtosCollection.doc(id).update(dados);
        _mostrarSnackBar('Produto updated!');
      }
    } catch (e) {
      _mostrarSnackBar('Erro ao salvar: $e');
    }
  }

  Future<void> _deletarProduto(String id) async {
    try {
      await _produtosCollection.doc(id).delete();
      _mostrarSnackBar('Produto removido!');
    } catch (e) {
      _mostrarSnackBar('Erro ao deletar: $e');
    }
  }

  void _confirmarDelecao(String? id, String? nome) {
    if (id == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Produto'),
        content: Text(
          'Tem certeza que deseja deletar permanentemente "${nome ?? 'Produto'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              _deletarProduto(id);
            },
            child: const Text('Deletar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _mostrarSnackBar(String mensagem) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<String?> _uploadImageToImgbb(XFile imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse('https://api.imgbb.com/1/upload'),
        body: {'key': '2c62e6faa523b884e6aa09ed2b36a573', 'image': base64Image},
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        return jsonResponse['data']['url'];
      } else {
        _mostrarSnackBar('Erro ao upload de imagem: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      _mostrarSnackBar('Erro ao fazer upload: $e');
      return null;
    }
  }

  // --- FORMULÁRIO DE CADASTRO/EDIÇÃO ---

  void _showFormDialog({Produto? produto}) {
    final bool isEditing = produto != null;

    final nomeController = TextEditingController(text: produto?.nome ?? '');
    final precoController = TextEditingController(
      text: produto?.preco.toString() ?? '',
    );
    final descController = TextEditingController(
      text: produto?.descricao ?? '',
    );
    final imagemController = TextEditingController(text: produto?.imagem ?? '');

    List<String> listaCategorias = controller.categorias
        .where((c) => c != 'Todos')
        .toList();
    String categoriaSelecionada = isEditing
        ? produto.categoria
        : listaCategorias.first;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: Text(isEditing ? 'Editar Produto' : 'Novo Produto'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nomeController,
                      decoration: const InputDecoration(
                        labelText: 'Nome do Produto',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: categoriaSelecionada,
                      decoration: const InputDecoration(labelText: 'Categoria'),
                      items: listaCategorias.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (novoValor) {
                        if (novoValor != null) {
                          setModalState(() => categoriaSelecionada = novoValor);
                        }
                      },
                    ),
                    TextField(
                      controller: precoController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Preço (R\$)',
                      ),
                    ),
                    TextField(
                      controller: descController,
                      decoration: const InputDecoration(labelText: 'Descrição'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 15),
                    _buildImagePickerPreview(imagemController, setModalState),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final preco = double.tryParse(precoController.text) ?? 0.0;
                    if (nomeController.text.isEmpty || preco <= 0) {
                      _mostrarSnackBar('Preencha nome e preço corretamente.');
                      return;
                    }

                    _salvarProduto(
                      id: produto?.id,
                      dados: {
                        'nome': nomeController.text,
                        'preco': preco,
                        'descricao': descController.text,
                        'categoria': categoriaSelecionada,
                        'imagem': imagemController.text,
                        'ativo': true,
                      },
                    );
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC41E3A),
                  ),
                  child: const Text(
                    'Salvar',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildImagePickerPreview(
    TextEditingController textController,
    StateSetter setModalState,
  ) {
    return Column(
      children: [
        Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: textController.text.isEmpty
              ? const Center(
                  child: Icon(Icons.image_search, size: 50, color: Colors.grey),
                )
              : textController.text.startsWith('http')
              ? Image.network(
                  textController.text,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(
                        Icons.broken_image,
                        size: 50,
                        color: Colors.red,
                      ),
                    );
                  },
                )
              : kIsWeb
              ? const Center(
                  child: Icon(Icons.cloud_upload, size: 50, color: Colors.blue),
                )
              : Image.file(
                  File(textController.text),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(
                        Icons.broken_image,
                        size: 50,
                        color: Colors.red,
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton.icon(
              onPressed: () async {
                final XFile? img = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                );
                if (img != null) {
                  setModalState(() {
                    textController.text = 'Enviando...';
                  });
                  final url = await _uploadImageToImgbb(img);
                  if (url != null) {
                    setModalState(() {
                      textController.text = url;
                    });
                    _mostrarSnackBar('Imagem enviada com sucesso!');
                  } else {
                    setModalState(() {
                      textController.text = '';
                    });
                  }
                }
              },
              icon: const Icon(Icons.photo),
              label: const Text('Galeria'),
            ),
            TextButton.icon(
              onPressed: () async {
                final XFile? img = await ImagePicker().pickImage(
                  source: ImageSource.camera,
                );
                if (img != null) {
                  setModalState(() {
                    textController.text = 'Enviando...';
                  });
                  final url = await _uploadImageToImgbb(img);
                  if (url != null) {
                    setModalState(() {
                      textController.text = url;
                    });
                    _mostrarSnackBar('Imagem enviada com sucesso!');
                  } else {
                    setModalState(() {
                      textController.text = '';
                    });
                  }
                }
              },
              icon: const Icon(Icons.camera_alt),
              label: const Text('Câmera'),
            ),
            TextButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) {
                    final urlController = TextEditingController();
                    return AlertDialog(
                      title: const Text('Colar URL da Imagem'),
                      content: TextField(
                        controller: urlController,
                        decoration: const InputDecoration(
                          hintText: 'https://exemplo.com/imagem.jpg',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancelar'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            if (urlController.text.isNotEmpty) {
                              setModalState(() {
                                textController.text = urlController.text;
                              });
                              Navigator.pop(ctx);
                            }
                          },
                          child: const Text('Confirmar'),
                        ),
                      ],
                    );
                  },
                );
              },
              icon: const Icon(Icons.link),
              label: const Text('URL'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFC41E3A),
        title: const Text(
          'Catálogo de Produtos',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [_buildCartBadge()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: _buildSearchBar(),
        ),
      ),
      body: Column(
        children: [
          _buildCategoriaSelector(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _produtosCollection.snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var produtos = snapshot.data!.docs
                    .map((doc) {
                      final dados = doc.data() as Map<String, dynamic>? ?? {};
                      return Produto(
                        id: doc.id,
                        nome: dados['nome']?.toString() ?? '',
                        preco:
                            double.tryParse(
                              dados['preco']?.toString() ?? '0',
                            ) ??
                            0.0,
                        descricao: dados['descricao']?.toString() ?? '',
                        categoria: dados['categoria']?.toString() ?? '',
                        imagem: dados['imagem']?.toString() ?? '',
                        ativo: dados['ativo'] as bool? ?? true,
                      );
                    })
                    .where((p) {
                      final bateCategoria =
                          controller.categoriaSelecionada == 'Todos' ||
                          p.categoria == controller.categoriaSelecionada;
                      final bateBusca = p.nome.toLowerCase().contains(
                        controller.busca.toLowerCase(),
                      );
                      return bateCategoria && bateBusca;
                    })
                    .toList();

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: produtos.length,
                  itemBuilder: (context, index) =>
                      _buildProdutoCard(produtos[index]),
                );
              },
            ),
          ),
        ],
      ),

      // O FloatingActionButton (Botão de adicionar produto) só aparece se for admin
      // Substitua o floatingActionButton antigo da sua ProdutosPage por este:
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminDashboard()),
                );
              },
              backgroundColor: const Color(0xFFC41E3A),
              icon: const Icon(Icons.admin_panel_settings, color: Colors.white),
              label: const Text(
                'Painel Admin',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 1),
    );
  }

  Widget _buildProdutoCard(Produto produto) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildProdutoImage(produto.imagem, height: 120)),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produto.nome,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'R\$ ${produto.preco.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Color(0xFFC41E3A),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // O botão de deletar só aparece/funciona se for admin
                  if (_isAdmin)
                    IconButton(
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.grey,
                        size: 20,
                      ),
                      onPressed: () =>
                          _confirmarDelecao(produto.id, produto.nome),
                    )
                  else
                    const SizedBox(
                      width: 20,
                    ), // Mantém o espaçamento se não for admin

                  IconButton(
                    icon: const Icon(
                      Icons.add_circle,
                      color: Color(0xFFC41E3A),
                    ),
                    onPressed: () => _showAddDialog(produto),
                  ),
                ],
              ),
            ],
          ),

          // O Botão de Edição flutuante em cima do card só aparece se for admin
          if (_isAdmin)
            Positioned(
              top: 5,
              right: 5,
              child: CircleAvatar(
                backgroundColor: Colors.white.withAlpha(230),
                radius: 18,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                  onPressed: () => _showFormDialog(produto: produto),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showAddDialog(Produto produto) {
    final TextEditingController qtyController = TextEditingController(
      text: '1',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Adicionar ${produto.nome}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Informe a quantidade desejada.'),
              const SizedBox(height: 16),
              TextField(
                controller: qtyController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantidade (unidades)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final qty = int.tryParse(qtyController.text) ?? 0;
                if (qty <= 0) {
                  _mostrarSnackBar('Informe uma quantidade válida.');
                } else {
                  for (int i = 0; i < qty; i++) {
                    carrinho.adicionar(produto);
                  }
                  Navigator.pop(context);
                  _mostrarSnackBar('$qty unidades adicionadas!');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC41E3A),
              ),
              child: const Text(
                'Adicionar',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // --- COMPONENTES AUXILIARES ---

  Widget _buildSearchBar() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        onChanged: controller.atualizarBusca,
        decoration: InputDecoration(
          hintText: 'Buscar produtos...',
          prefixIcon: Icon(
            Icons.search,
            color: theme.colorScheme.onSurface.withOpacity(0.7),
          ),
          filled: true,
          fillColor: theme.colorScheme.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        style: TextStyle(color: theme.colorScheme.onSurface),
      ),
    );
  }

  Widget _buildCategoriaSelector() {
    final theme = Theme.of(context);
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: controller.categorias.map((cat) {
          bool isAtiva = controller.categoriaSelecionada == cat;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: ChoiceChip(
              label: Text(cat),
              selected: isAtiva,
              onSelected: (_) => controller.selecionarCategoria(cat),
              selectedColor: const Color(0xFFC41E3A),
              backgroundColor: theme.colorScheme.surface,
              labelStyle: TextStyle(
                color: isAtiva ? Colors.white : theme.colorScheme.onSurface,
              ),
              side: BorderSide(
                color: theme.colorScheme.onSurface.withOpacity(0.12),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProdutoImage(String imagem, {required double height}) {
    if (imagem.startsWith('http')) {
      return Image.network(imagem, fit: BoxFit.cover, width: double.infinity);
    }
    if (imagem.isNotEmpty && File(imagem).existsSync()) {
      return Image.file(
        File(imagem),
        fit: BoxFit.cover,
        width: double.infinity,
      );
    }
    return Container(
      height: height,
      color: Colors.grey[300],
      child: const Icon(Icons.image_not_supported, color: Colors.grey),
    );
  }

  Widget _buildCartBadge() {
    return ListenableBuilder(
      listenable: carrinho,
      builder: (context, _) {
        int qtd = carrinho.getQuantidadeTotal();
        return Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.shopping_cart, color: Colors.white),
              onPressed: () => Navigator.pushNamed(context, '/checkout'),
            ),
            if (qtd > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.yellow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  child: Text(
                    '$qtd',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
