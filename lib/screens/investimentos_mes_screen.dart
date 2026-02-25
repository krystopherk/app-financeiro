import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../icon_utils.dart';
import 'cadastrar_investimento_screen.dart';

class InvestimentosMesScreen extends StatefulWidget {
  final int ano;
  final String mes;

  const InvestimentosMesScreen({super.key, required this.ano, required this.mes});

  @override
  State<InvestimentosMesScreen> createState() => _InvestimentosMesScreenState();
}

class _InvestimentosMesScreenState extends State<InvestimentosMesScreen> {
  String _busca = "";
  final Color _corCofre = const Color(0xFF4DB6AC); // Ciano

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
          "Investimento - ${widget.mes}",
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // BARRA DE PESQUISA
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: TextField(
                onChanged: (value) => setState(() => _busca = value.toLowerCase()),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Pesquisar investimento...",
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

            // LISTA DE INVESTIMENTOS
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('movimentacoes')
                    .where('ano', isEqualTo: widget.ano)
                    .where('mes_nome', isEqualTo: widget.mes.toUpperCase())
                    .where('categoria', isEqualTo: 'INVESTIMENTO')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                  var docs = snapshot.data!.docs.where((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    String desc = (data['descricao'] ?? "").toString().toLowerCase();
                    return desc.contains(_busca);
                  }).toList();

                  double totalInvestido = docs.fold(0, (sum, item) {
                    var data = item.data() as Map<String, dynamic>;
                    double val = (data['valor'] ?? 0).toDouble();
                    return data['tipo_fluxo'] == 'saida' ? sum + val : sum - val;
                  });

                  return Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          // Padding inferior aumentado para garantir que o scroll passe do botão
                          padding: EdgeInsets.fromLTRB(15, 10, 15, 120 + paddingBottom),
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            var data = docs[index].data() as Map<String, dynamic>;
                            return _buildCardInvestimento(data, docs[index].id);
                          },
                        ),
                      ),

                      // RODAPÉ PRETO (Igual à tela de Entradas)
                      Container(
                        width: double.infinity,
                        color: const Color(0xFF121212),
                        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + paddingBottom),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                                "TOTAL VISÍVEL",
                                style: TextStyle(color: Colors.white38, fontSize: 13, fontWeight: FontWeight.bold)
                            ),
                            Text(
                              "R\$ ${totalInvestido.toStringAsFixed(2).replaceAll('.', ',')}",
                              style: TextStyle(color: _corCofre, fontSize: 26, fontWeight: FontWeight.bold),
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

      // BOTÃO ADICIONAR COM O PADDING DE 70 (Igual ao seu exemplo)
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CadastrarInvestimentoScreen(ano: widget.ano, mes: widget.mes),
              ),
            );
          },
          backgroundColor: _corCofre,
          icon: const Icon(Icons.add, color: Colors.black),
          label: const Text("Adicionar", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildCardInvestimento(Map<String, dynamic> data, String id) {
    bool isAporte = data['tipo_fluxo'] == 'saida';

    // CORES DINÂMICAS:
    final Color corValor = isAporte ? const Color(0xFF81C784) : const Color(0xFFFFB74D);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: const Color(0xFF1F1F1F),
          borderRadius: BorderRadius.circular(15)
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: corValor.withOpacity(0.1),
            child: Icon(
              isAporte ? Icons.trending_up : Icons.trending_down,
              color: corValor,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    data['descricao'] ?? "",
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)
                ),
                Text(
                    isAporte ? "Aporte no Cofre" : "Resgate Realizado",
                    style: const TextStyle(color: Colors.white38, fontSize: 12)
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "R\$ ${data['valor'].toStringAsFixed(2).replaceAll('.', ',')}",
                style: TextStyle(
                    color: corValor, // APLICANDO A COR DINÂMICA AQUI
                    fontWeight: FontWeight.bold,
                    fontSize: 16
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_note, color: Colors.blueAccent, size: 28),
                    onPressed: () {
                      // NAVEGAÇÃO PARA EDIÇÃO
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CadastrarInvestimentoScreen(
                            ano: widget.ano,
                            mes: widget.mes,
                            dadosEdicao: data,   // Passa os dados atuais do card
                            idDocumento: id,     // Passa o ID para o Firestore saber qual doc atualizar
                          ),
                        ),
                      );
                    },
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

  void _confirmarExclusao(String id, String descricao) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1F1F1F),
        title: const Text("Excluir Investimento", style: TextStyle(color: Colors.white)),
        content: Text("Deseja excluir '$descricao'?", style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('movimentacoes').doc(id).delete();
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Excluir", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}