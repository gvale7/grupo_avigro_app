import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../models/produto.dart';
import '../services/produto_service.dart';

class AdminProdutosPage extends StatefulWidget {
  const AdminProdutosPage({super.key});

  @override
  State<AdminProdutosPage> createState() => _AdminProdutosPageState();
}

class _AdminProdutosPageState extends State<AdminProdutosPage> {
  final ProdutoService _produtoService = ProdutoService();
  final Color vermelhoAvigro = const Color(0xFFC41E3A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gerenciar Produtos',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: vermelhoAvigro,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: vermelhoAvigro,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showProductFormDialog(),
      ),
      body: StreamBuilder<List<Produto>>(
        stream: _produtoService.listarProdutos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Erro ao carregar os dados.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: vermelhoAvigro),
            );
          }

          final produtos = snapshot.data ?? [];

          if (produtos.isEmpty) {
            return const Center(child: Text('Nenhum produto cadastrado.'));
          }

          return ListView.builder(
            itemCount: produtos.length,
            padding: const EdgeInsets.all(8),
            itemBuilder: (context, index) {
              final prod = produtos[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[200],
                    backgroundImage:
                        prod.imagem.startsWith('http') ||
                            prod.imagem.startsWith('assets')
                        ? null
                        : const AssetImage('assets/images/logo_avigro.png'),
                    child: prod.imagem.startsWith('http')
                        ? ClipOval(
                            child: Image.network(
                              prod.imagem,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            ),
                          )
                        : null,
                  ),
                  title: Text(
                    prod.nome,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'R\$ ${prod.preco.toStringAsFixed(2)} | ${prod.categoria}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: prod.ativo,
                        activeThumbColor: vermelhoAvigro,
                        onChanged: prod.id != null && prod.id!.isNotEmpty
                            ? (val) => _produtoService.alternarStatusProduto(
                                prod.id!,
                                val,
                              )
                            : null,
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showProductFormDialog(produto: prod),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmarDelecao(prod.id, prod.nome),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showProductFormDialog({Produto? produto}) {
    final bool isEditing = produto != null;
    final formKey = GlobalKey<FormState>();

    final nameCtrl = TextEditingController(text: isEditing ? produto.nome : '');
    final descCtrl = TextEditingController(
      text: isEditing ? produto.descricao : '',
    );
    final priceCtrl = TextEditingController(
      text: isEditing ? produto.preco.toString() : '',
    );
    final imgCtrl = TextEditingController(
      text: isEditing ? produto.imagem : '',
    );
    final catCtrl = TextEditingController(
      text: isEditing ? produto.categoria : 'Frango',
    );

    bool isUploadingImage = false;
    // IMPORTANTE: Insira sua chave real da API do ImgBB aqui
    const String imgbbApiKey = '2c62e6faa523b884e6aa09ed2b36a573';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          // --- FUNÇÕES DE UPLOAD INTERNAS AO MODAL ---
          Future<void> uploadToImgBB(File imageFile) async {
            setDialogState(() => isUploadingImage = true);

            try {
              List<int> imageBytes = await imageFile.readAsBytes();
              String base64Image = base64Encode(imageBytes);

              final url = Uri.parse('https://api.imgbb.com/1/upload');
              final response = await http.post(
                url,
                body: {'key': imgbbApiKey, 'image': base64Image},
              );

              if (response.statusCode == 200) {
                final jsonResponse = jsonDecode(response.body);
                final String uploadedUrl = jsonResponse['data']['url'];

                setDialogState(() {
                  imgCtrl.text = uploadedUrl;
                });

                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Imagem enviada com sucesso!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } else {
                throw Exception('Falha ao enviar imagem.');
              }
            } catch (e) {
              if (dialogContext.mounted) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Erro ao enviar imagem. Tente novamente.'),
                    backgroundColor: Color(0xFFC41E3A),
                  ),
                );
              }
            } finally {
              setDialogState(() => isUploadingImage = false);
            }
          }

          Future<void> pickImage(ImageSource source) async {
            final picker = ImagePicker();
            final pickedFile = await picker.pickImage(
              source: source,
              imageQuality: 70,
            );

            if (pickedFile != null) {
              await uploadToImgBB(File(pickedFile.path));
            }
          }

          void showImageSourceModal() {
            showModalBottomSheet(
              context: dialogContext,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (bottomSheetCtx) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Selecione a origem da imagem',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          InkWell(
                            onTap: () {
                              Navigator.pop(bottomSheetCtx);
                              pickImage(ImageSource.camera);
                            },
                            child: Column(
                              children: [
                                Icon(
                                  Icons.camera_alt_outlined,
                                  size: 40,
                                  color: vermelhoAvigro,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Câmera',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: vermelhoAvigro,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              Navigator.pop(bottomSheetCtx);
                              pickImage(ImageSource.gallery);
                            },
                            child: Column(
                              children: [
                                Icon(
                                  Icons.photo_library_outlined,
                                  size: 40,
                                  color: vermelhoAvigro,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Galeria',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: vermelhoAvigro,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            );
          }

          // --- ESTRUTURA DO MODAL ---
          return AlertDialog(
            title: Text(isEditing ? 'Editar Produto' : 'Cadastrar Produto'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome do Produto',
                      ),
                      validator: (v) => v!.isEmpty ? 'Campo obrigatório' : null,
                    ),
                    TextFormField(
                      controller: descCtrl,
                      decoration: const InputDecoration(labelText: 'Descrição'),
                      maxLines: 2,
                    ),
                    TextFormField(
                      controller: priceCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Preço (Ex: 19.90)',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => double.tryParse(v ?? '') == null
                          ? 'Preço inválido'
                          : null,
                    ),
                    TextFormField(
                      controller: catCtrl,
                      decoration: const InputDecoration(labelText: 'Categoria'),
                    ),
                    const SizedBox(height: 16),

                    // --- CAMPO DE IMAGEM ATUALIZADO ---
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: imgCtrl,
                            decoration: const InputDecoration(
                              labelText: 'URL da Imagem',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 48, // Altura compatível com o TextFormField
                          child: ElevatedButton.icon(
                            onPressed: isUploadingImage
                                ? null
                                : showImageSourceModal,
                            icon: isUploadingImage
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.upload_file,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                            label: Text(
                              isUploadingImage ? 'Enviando...' : 'Upload',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: vermelhoAvigro,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: vermelhoAvigro,
                ),
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    final novoProduto = Produto(
                      id: isEditing ? produto.id : '',
                      nome: nameCtrl.text.trim(),
                      descricao: descCtrl.text.trim(),
                      preco: double.parse(priceCtrl.text.trim()),
                      imagem: imgCtrl.text.trim().isEmpty
                          ? 'assets/images/logo_avigro.png'
                          : imgCtrl.text.trim(),
                      categoria: catCtrl.text.trim(),
                      ativo: isEditing ? produto.ativo : true,
                    );

                    if (isEditing) {
                      await _produtoService.editarProduto(novoProduto);
                    } else {
                      await _produtoService.adicionarProduto(novoProduto);
                    }

                    if (mounted) Navigator.pop(ctx);
                  }
                },
                child: const Text(
                  'Salvar',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmarDelecao(String? id, String? nome) {
    if (id == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Produto'),
        content: Text(
          'Tem certeza que deseja apagar permanentemente "${nome ?? 'Produto'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await _produtoService.deletarProduto(id);
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text('Apagar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
