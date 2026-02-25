import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../icon_utils.dart'; // Importando seu arquivo global de ícones

class GerenciarCategoriasScreen extends StatefulWidget {
  const GerenciarCategoriasScreen({super.key});

  @override
  State<GerenciarCategoriasScreen> createState() => _GerenciarCategoriasScreenState();
}

class _GerenciarCategoriasScreenState extends State<GerenciarCategoriasScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _nomeController = TextEditingController();
  String? _iconeSelecionado;
  bool _estaSalvando = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _abrirDialogoCategoria({DocumentSnapshot? doc}) {
    bool ehEdicao = doc != null;

    if (ehEdicao) {
      _nomeController.text = doc['nome'];
      _iconeSelecionado = doc['icone'];
    } else {
      _nomeController.clear();
      _iconeSelecionado = null;
    }

    _estaSalvando = false;
    String tipoAtual = _tabController.index == 0 ? 'entrada' : 'saida';

    showDialog(
      context: context,
      barrierDismissible: !_estaSalvando,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1F1F1F),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              title: Text(
                  ehEdicao ? "Editar Categoria" : "Nova Categoria",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: MediaQuery.of(context).size.height * 0.6,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _nomeController,
                      enabled: !_estaSalvando,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Nome da categoria",
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: const Color(0xFF2C2C2C),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Escolha um ícone:", style: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 15),
                    Expanded(
                      child: GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 20,
                          crossAxisSpacing: 20,
                        ),
                        // USANDO O MAPA GLOBAL:
                        itemCount: AppIcons.todos.length,
                        itemBuilder: (context, index) {
                          // Extraímos a chave (String) e o ícone (IconData) do mapa global
                          String chave = AppIcons.todos.keys.elementAt(index);
                          IconData icone = AppIcons.todos[chave]!;
                          bool selecionado = _iconeSelecionado == chave;

                          return GestureDetector(
                            onTap: _estaSalvando ? null : () => setDialogState(() => _iconeSelecionado = chave),
                            child: Container(
                              decoration: BoxDecoration(
                                color: selecionado ? Colors.blueAccent.withOpacity(0.3) : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selecionado ? Colors.blueAccent : Colors.transparent,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                icone,
                                color: selecionado ? Colors.blueAccent : Colors.white60,
                                size: 30,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _estaSalvando ? null : () => Navigator.pop(context),
                  child: const Text("Cancelar", style: TextStyle(color: Colors.blueAccent)),
                ),
                ElevatedButton(
                  onPressed: _estaSalvando
                      ? null
                      : () => _salvarCategoria(
                      tipo: tipoAtual,
                      docId: ehEdicao ? doc.id : null,
                      setDialogState: setDialogState
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF90CAF9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    minimumSize: const Size(100, 45),
                  ),
                  child: _estaSalvando
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                  )
                      : Text(
                      ehEdicao ? "Salvar Alterações" : "Salvar",
                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _salvarCategoria({required String tipo, String? docId, required StateSetter setDialogState}) async {
    String nome = _nomeController.text.trim();

    if (nome.isEmpty || _iconeSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Preencha o nome e selecione um ícone."), backgroundColor: Colors.orangeAccent),
      );
      return;
    }

    setDialogState(() => _estaSalvando = true);

    try {
      final dados = {'nome': nome, 'icone': _iconeSelecionado, 'tipo': tipo};

      if (docId != null) {
        await FirebaseFirestore.instance.collection('categorias').doc(docId).update(dados);
      } else {
        await FirebaseFirestore.instance.collection('categorias').add(dados);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e"), backgroundColor: Colors.redAccent));
      setDialogState(() => _estaSalvando = false);
    }
  }

  void _confirmarExclusao(BuildContext context, DocumentSnapshot doc) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1F1F1F),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFE57373)),
              SizedBox(width: 10),
              Text("Excluir Categoria", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            "Tem certeza que deseja excluir '${doc['nome']}'?\nEsta ação não poderá ser desfeita.",
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCELAR", style: TextStyle(color: Colors.blueAccent)),
            ),
            ElevatedButton(
              onPressed: () async {
                await FirebaseFirestore.instance.collection('categorias').doc(doc.id).delete();
                if (context.mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE57373)),
              child: const Text("EXCLUIR", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        title: const Text("Gerenciar Categorias", style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.blueAccent),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blueAccent,
          labelColor: Colors.blueAccent,
          unselectedLabelColor: Colors.white38,
          tabs: const [Tab(text: "Entradas"), Tab(text: "Despesas")],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [_buildListaCategorias('entrada'), _buildListaCategorias('saida')],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF90CAF9),
        onPressed: _abrirDialogoCategoria,
        child: const Icon(Icons.add, color: Colors.black, size: 30),
      ),
    );
  }

  Widget _buildListaCategorias(String tipo) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('categorias').where('tipo', isEqualTo: tipo).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var docs = snapshot.data!.docs;
        return ListView.builder(
          padding: const EdgeInsets.all(15),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  // USANDO O MÉTODO GLOBAL PARA EXIBIR NA LISTA:
                  Icon(
                      AppIcons.getIcon(data['icone']),
                      color: Colors.blueAccent
                  ),
                  const SizedBox(width: 20),
                  Expanded(child: Text(data['nome'], style: const TextStyle(color: Colors.white, fontSize: 18))),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blueAccent),
                    onPressed: () => _abrirDialogoCategoria(doc: docs[index]),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Color(0xFFE57373)),
                    onPressed: () => _confirmarExclusao(context, docs[index]),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}