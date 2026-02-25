import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cadastrar_gasto_variavel_screen.dart';
import '../icon_utils.dart';

class GastosVariaveisScreen extends StatefulWidget {
  final int ano;
  final String mes;

  const GastosVariaveisScreen({super.key, required this.ano, required this.mes});

  @override
  State<GastosVariaveisScreen> createState() => _GastosVariaveisScreenState();
}

class _GastosVariaveisScreenState extends State<GastosVariaveisScreen> {
  String _busca = "";
  List<String> _categoriasSelecionadas = [];

  // COR DO PRINT: Âmbar/Laranja suave
  final Color _corDestaque = const Color(0xFFFBC02D);

  @override
  Widget build(BuildContext context) {
    double paddingBottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.blueAccent),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Gastos Variáveis - ${widget.mes}",
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.blueAccent),
            onPressed: _abrirFiltroCategorias,
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // BARRA DE PESQUISA
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              child: TextField(
                onChanged: (value) => setState(() => _busca = value.toLowerCase()),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Pesquisar gasto...",
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF1F1F1F),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // LISTA DE MOVIMENTAÇÕES
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('movimentacoes')
                    .where('ano', isEqualTo: widget.ano)
                    .where('mes_nome', isEqualTo: widget.mes.toUpperCase())
                    .where('tipo_fluxo', isEqualTo: 'saida')
                    .where('subtipo', isEqualTo: 'variavel')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                  var docs = snapshot.data!.docs.where((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    String descricao = (data['descricao'] ?? "").toString().toLowerCase();
                    String categoria = data['categoria'] ?? "";

                    bool bateBusca = descricao.contains(_busca);
                    bool bateCategoria = _categoriasSelecionadas.isEmpty || _categoriasSelecionadas.contains(categoria);

                    return bateBusca && bateCategoria;
                  }).toList();

                  double totalVisivel = docs.fold(0, (sum, item) => sum + (item['valor'] ?? 0));

                  return Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          padding: EdgeInsets.fromLTRB(15, 10, 15, 120 + paddingBottom),
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            var data = docs[index].data() as Map<String, dynamic>;
                            return _buildCardVariavel(data, docs[index].id);
                          },
                        ),
                      ),

                      // RODAPÉ COM TOTAL
                      Container(
                        width: double.infinity,
                        color: const Color(0xFF121212),
                        padding: EdgeInsets.fromLTRB(25, 20, 25, 20 + paddingBottom),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("TOTAL VISÍVEL", style: TextStyle(color: Colors.white38, fontWeight: FontWeight.bold)),
                            Text(
                              "R\$ ${totalVisivel.toStringAsFixed(2).replaceAll('.', ',')}",
                              style: TextStyle(color: _corDestaque, fontSize: 26, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: FloatingActionButton.extended(
          onPressed: () => _navegarCadastro(null, null),
          backgroundColor: _corDestaque,
          icon: const Icon(Icons.add, color: Colors.black),
          label: const Text("Adicionar Gasto", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildCardVariavel(Map<String, dynamic> data, String id) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: _corDestaque.withOpacity(0.1),
            radius: 25,
            child: Icon(
              AppIcons.getIcon(data['icone_nome'] ?? data['icone']),
              color: _corDestaque,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data['descricao'] ?? "",
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                Text("${data['categoria']}", style: const TextStyle(color: Colors.white38, fontSize: 13)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "R\$ ${data['valor'].toStringAsFixed(2).replaceAll('.', ',')}",
                style: TextStyle(color: _corDestaque, fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_note, color: Colors.blueAccent, size: 28),
                    onPressed: () => _navegarCadastro(data, id),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 28),
                    onPressed: () => _confirmarExclusao(id, data['descricao']),
                  ),
                ],
              )
            ],
          )
        ],
      ),
    );
  }

  void _navegarCadastro(Map<String, dynamic>? dados, String? id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CadastrarGastoVariavelScreen(
          ano: widget.ano,
          mes: widget.mes,
          dadosEdicao: dados,
          idDocumento: id,
        ),
      ),
    );
  }

  void _confirmarExclusao(String id, String descricao) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1F1F1F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Excluir Gasto?", style: TextStyle(color: Colors.white)),
        content: Text("Deseja apagar '$descricao'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("NÃO")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await FirebaseFirestore.instance.collection('movimentacoes').doc(id).delete();
              if (mounted) Navigator.pop(context);
            },
            child: const Text("EXCLUIR", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _abrirFiltroCategorias() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: const Color(0xFF1F1F1F),
                title: const Text("Filtrar Categorias", style: TextStyle(color: Colors.white)),
                content: SizedBox(
                  width: double.maxFinite,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('categorias').where('tipo', isEqualTo: 'saida').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                      return ListView(
                        shrinkWrap: true,
                        children: snapshot.data!.docs.map((doc) {
                          String nome = doc['nome'];
                          bool selecionado = _categoriasSelecionadas.contains(nome);
                          return CheckboxListTile(
                            title: Text(nome, style: const TextStyle(color: Colors.white)),
                            value: selecionado,
                            onChanged: (val) => setDialogState(() => val! ? _categoriasSelecionadas.add(nome) : _categoriasSelecionadas.remove(nome)),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text("FECHAR")),
                  ElevatedButton(
                    onPressed: () { setState(() {}); Navigator.pop(context); },
                    child: const Text("APLICAR"),
                  ),
                ],
              );
            }
        );
      },
    );
  }
}