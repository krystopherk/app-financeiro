import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cadastrar_conta_fixa_screen.dart';
import '../icon_utils.dart';

class ContasFixasScreen extends StatefulWidget {
  final int ano;
  final String mes;

  const ContasFixasScreen({super.key, required this.ano, required this.mes});

  @override
  State<ContasFixasScreen> createState() => _ContasFixasScreenState();
}

class _ContasFixasScreenState extends State<ContasFixasScreen> {
  String _busca = "";
  bool _apenasPendentes = false;
  List<String> _categoriasSelecionadas = [];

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
          "Contas Fixas - ${widget.mes}",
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              child: TextField(
                onChanged: (value) => setState(() => _busca = value.toLowerCase()),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Pesquisar...",
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF1F1F1F),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Mostrar apenas pendentes", style: TextStyle(color: Colors.white, fontSize: 16)),
                  Switch(
                    value: _apenasPendentes,
                    activeColor: Colors.white,
                    activeTrackColor: Colors.blueAccent,
                    onChanged: (val) => setState(() => _apenasPendentes = val),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('movimentacoes')
                    .where('ano', isEqualTo: widget.ano)
                    .where('mes_nome', isEqualTo: widget.mes.toUpperCase())
                    .where('tipo_fluxo', isEqualTo: 'saida')
                    .where('subtipo', isEqualTo: 'fixa')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                  var docs = snapshot.data!.docs.where((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    bool bateBusca = data['descricao'].toString().toLowerCase().contains(_busca);
                    bool bateCategoria = _categoriasSelecionadas.isEmpty || _categoriasSelecionadas.contains(data['categoria']);
                    bool batePendente = !_apenasPendentes || (data['pago'] == false);

                    return bateBusca && bateCategoria && batePendente;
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
                            return _buildCardContaFixa(data, docs[index].id);
                          },
                        ),
                      ),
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
                              style: const TextStyle(color: Color(0xFFE57373), fontSize: 26, fontWeight: FontWeight.bold),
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
          backgroundColor: const Color(0xFFE57373),
          icon: const Icon(Icons.add, color: Colors.black),
          label: const Text("Adicionar", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildCardContaFixa(Map<String, dynamic> data, String id) {
    bool isPago = data['pago'] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE57373).withOpacity(0.1),
                radius: 25,
                child: Icon(
                  AppIcons.getIcon(data['icone_nome']), // Aqui usa 'data' porque é o parâmetro da função
                  color: const Color(0xFFE57373),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data['descricao'] ?? "",
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text("${data['categoria']}", style: const TextStyle(color: Colors.white38, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(isPago ? Icons.check_circle : Icons.warning_amber_rounded,
                            color: isPago ? Colors.greenAccent : Colors.orangeAccent, size: 16),
                        const SizedBox(width: 5),
                        Text(isPago ? "Pago" : "Pendente",
                            style: TextStyle(color: isPago ? Colors.greenAccent : Colors.orangeAccent,
                                fontSize: 13, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "R\$ ${data['valor'].toStringAsFixed(2).replaceAll('.', ',')}",
                    style: const TextStyle(color: Color(0xFFE57373), fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _confirmarAlteracaoPagamento(id, isPago, data['descricao']),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isPago ? Colors.greenAccent.withOpacity(0.1) : Colors.orangeAccent.withOpacity(0.05),
                        border: Border.all(
                            color: isPago ? Colors.greenAccent : Colors.orangeAccent.withOpacity(0.5),
                            width: 1.5
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                          isPago ? Icons.check_circle : Icons.priority_high,
                          color: isPago ? Colors.greenAccent : Colors.orangeAccent,
                          size: 28
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
          const Divider(color: Colors.white10, height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_note, color: Colors.blueAccent, size: 30),
                onPressed: () => _navegarCadastro(data, id),
              ),
              const SizedBox(width: 10),
              IconButton(
                icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 30),
                onPressed: () => _confirmarExclusao(id, data['descricao']),
              ),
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
        builder: (context) => CadastrarContaFixaScreen(
          ano: widget.ano,
          mes: widget.mes,
          dadosEdicao: dados,
          idDocumento: id,
        ),
      ),
    );
  }

  void _confirmarAlteracaoPagamento(String id, bool statusAtual, String descricao) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1F1F1F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
                statusAtual ? Icons.history : Icons.check_circle,
                color: statusAtual ? Colors.orangeAccent : Colors.greenAccent
            ),
            const SizedBox(width: 10),
            Text(
              statusAtual ? "Estornar?" : "Pagar Conta?",
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          statusAtual
              ? "Deseja marcar '$descricao' como PENDENTE novamente?"
              : "Você confirma que pagou a conta '$descricao'?",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection('movimentacoes')
                  .doc(id)
                  .update({'pago': !statusAtual});
              if (mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: statusAtual ? Colors.orangeAccent : Colors.greenAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
                statusAtual ? "REVERTER" : "CONFIRMAR PAGAMENTO",
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)
            ),
          ),
        ],
      ),
    );
  }

  void _confirmarExclusao(String id, String descricao) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1F1F1F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever, color: Colors.redAccent),
            SizedBox(width: 10),
            Text("Excluir Conta", style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(
          "Tem certeza que deseja excluir '$descricao'? Esta ação não pode ser desfeita.",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('movimentacoes').doc(id).delete();
              if (mounted) Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Conta excluída com sucesso"), backgroundColor: Colors.redAccent),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("EXCLUIR", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                title: const Text("Filtrar Categorias", style: TextStyle(color: Colors.white)),
                content: SizedBox(
                  width: double.maxFinite,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('categorias')
                        .where('tipo', isEqualTo: 'saida')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                      var categorias = snapshot.data!.docs;

                      return ListView(
                        shrinkWrap: true,
                        children: categorias.map((doc) {
                          String nome = doc['nome'];
                          String iconeNome = doc['icone'] ?? 'receipt_long';
                          bool selecionado = _categoriasSelecionadas.contains(nome);

                          return CheckboxListTile(
                            title: Text(nome, style: const TextStyle(color: Colors.white)),
                            secondary: Icon(
                                AppIcons.getIcon(iconeNome), // CORRIGIDO: Aqui deve usar 'iconeNome'
                                color: const Color(0xFFE57373)
                            ),
                            value: selecionado,
                            activeColor: const Color(0xFFE57373),
                            onChanged: (val) {
                              setDialogState(() {
                                val! ? _categoriasSelecionadas.add(nome) : _categoriasSelecionadas.remove(nome);
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      setState(() => _categoriasSelecionadas.clear());
                      Navigator.pop(context);
                    },
                    child: const Text("LIMPAR", style: TextStyle(color: Colors.white38)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {});
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE57373)),
                    child: const Text("APLICAR", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
                ],
              );
            }
        );
      },
    );
  }
}