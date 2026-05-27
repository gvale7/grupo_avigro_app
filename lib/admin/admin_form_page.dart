import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grupo_avigro_2/pages/produtos_controller.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../models/produto.dart';

class AdminFormPage extends StatefulWidget {
  final Produto?
  produto; // Se receber um produto, entra em modo EDIÇÃO. Se for null, entra em modo NOVO.

  const AdminFormPage({super.key, this.produto});

  @override
  State<AdminFormPage> createState() => _AdminFormPageState();
}

class _AdminFormPageState extends State<AdminFormPage> {
  final ProdutosController controller = ProdutosController();
  final CollectionReference _produtosCollection = FirebaseFirestore.instance
      .collection('produtos');

  final _formKey = GlobalKey<FormState>();
  late TextEditingController nomeController;
  late TextEditingController precoController;
  late TextEditingController descController;
  late TextEditingController imagemController;

  String categoriaSelecionada = '';
  List<String> listaCategorias = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    // Preenche os campos se for edição, ou deixa vazio se for um novo produto
    nomeController = TextEditingController(text: widget.produto?.nome ?? '');
    precoController = TextEditingController(
      text: widget.produto?.preco.toString() ?? '',
    );
    descController = TextEditingController(
      text: widget.produto?.descricao ?? '',
    );
    imagemController = TextEditingController(
      text: widget.produto?.imagem ?? '',
    );

    // Puxa as categorias do seu controller tirando a opção "Todos"
    listaCategorias = controller.categorias.where((c) => c != 'Todos').toList();

    // Define qual categoria começa selecionada
    if (widget.produto != null) {
      categoriaSelecionada = widget.produto!.categoria;
    } else {
      categoriaSelecionada = listaCategorias.isNotEmpty
          ? listaCategorias.first
          : '';
    }
  }

  @override
  void dispose() {
    nomeController.dispose();
    precoController.dispose();
    descController.dispose();
    imagemController.dispose();
    controller.dispose();
    super.dispose();
  }

  void _mostrarSnackBar(String mensagem) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  // --- FUNÇÃO DE UPLOAD PARA O IMGBB ---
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
        _mostrarSnackBar('Erro no servidor ImgBB: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      _mostrarSnackBar('Erro ao fazer upload: $e');
      return null;
    }
  }

  // --- FUNÇÃO DE SALVAR / ATUALIZAR NO FIRESTORE ---
  Future<void> _salvarProduto() async {
    if (!_formKey.currentState!.validate()) return;

    final precoText = precoController.text.trim().replaceAll(',', '.');
    final preco = double.tryParse(precoText) ?? 0.0;
    if (preco <= 0) {
      _mostrarSnackBar('Por favor, insira um preço válido.');
      return;
    }

    setState(() => _isSaving = true);

    final dados = {
      'nome': nomeController.text.trim(),
      'preco': preco,
      'descricao': descController.text.trim(),
      'categoria': categoriaSelecionada,
      'imagem': imagemController.text.trim(),
      'ativo': true,
    };

    try {
      if (widget.produto == null) {
        // Criar produto novo
        await _produtosCollection.add(dados);
        _mostrarSnackBar('Produto cadastrado com sucesso!');
      } else {
        // Atualizar produto existente
        await _produtosCollection.doc(widget.produto!.id).update(dados);
        _mostrarSnackBar('Produto atualizado!');
      }
      if (mounted) Navigator.pop(context); // Volta para o Dashboard de gráficos
    } catch (e) {
      _mostrarSnackBar('Erro ao salvar: $e');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.produto != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFC41E3A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          isEditing ? 'Editar Produto' : 'Adicionar Novo Produto',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isSaving
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFC41E3A)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: nomeController,
                      decoration: const InputDecoration(
                        labelText: 'Nome do Produto',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Insira o nome'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // --- SELETOR DE CATEGORIA REPLICADO ---
                    DropdownButtonFormField<String>(
                      value: categoriaSelecionada.isNotEmpty
                          ? categoriaSelecionada
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Categoria',
                        border: OutlineInputBorder(),
                      ),
                      items: listaCategorias.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (novoValor) {
                        if (novoValor != null) {
                          setState(() => categoriaSelecionada = novoValor);
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: precoController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Preço (R\$)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Insira o preço';
                        }
                        final normalized = value.replaceAll(',', '.');
                        if (double.tryParse(normalized) == null) {
                          return 'Preço inválido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: descController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- COMPONENTE DE UPLOAD DE IMAGEM COM PREVIEW REPLICADO ---
                    _buildImagePickerPreview(),
                    const SizedBox(height: 32),

                    ElevatedButton(
                      onPressed: _salvarProduto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC41E3A),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        isEditing ? 'Salvar Alterações' : 'Cadastrar Produto',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // --- WIDGET DE PREVIEW DE IMAGEM IGUAL À TELA DE PRODUTOS ---
  Widget _buildImagePickerPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Imagem do Produto',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Container(
          height: 140,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: imagemController.text.isEmpty
              ? const Center(
                  child: Icon(Icons.image_search, size: 50, color: Colors.grey),
                )
              : imagemController.text == 'Enviando...'
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFFC41E3A)),
                )
              : imagemController.text.startsWith('http')
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.network(
                    imagemController.text,
                    fit: BoxFit.cover,
                  ),
                )
              : kIsWeb
              ? const Center(
                  child: Icon(Icons.cloud_upload, size: 50, color: Colors.blue),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.file(
                    File(imagemController.text),
                    fit: BoxFit.cover,
                  ),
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
                  setState(() => imagemController.text = 'Enviando...');
                  final url = await _uploadImageToImgbb(img);
                  setState(() => imagemController.text = url ?? '');
                }
              },
              icon: const Icon(Icons.photo, color: Color(0xFFC41E3A)),
              label: const Text(
                'Galeria',
                style: TextStyle(color: Colors.black87),
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final XFile? img = await ImagePicker().pickImage(
                  source: ImageSource.camera,
                );
                if (img != null) {
                  setState(() => imagemController.text = 'Enviando...');
                  final url = await _uploadImageToImgbb(img);
                  setState(() => imagemController.text = url ?? '');
                }
              },
              icon: const Icon(Icons.camera_alt, color: Color(0xFFC41E3A)),
              label: const Text(
                'Câmera',
                style: TextStyle(color: Colors.black87),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) {
                    final urlController = TextEditingController(
                      text: imagemController.text.startsWith('http')
                          ? imagemController.text
                          : '',
                    );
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
                              setState(
                                () =>
                                    imagemController.text = urlController.text,
                              );
                              Navigator.pop(ctx);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFC41E3A),
                          ),
                          child: const Text(
                            'Confirmar',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
              icon: const Icon(Icons.link, color: Color(0xFFC41E3A)),
              label: const Text('URL', style: TextStyle(color: Colors.black87)),
            ),
          ],
        ),
      ],
    );
  }
}
