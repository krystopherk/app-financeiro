import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cadastrar_entrada_screen.dart';
import '../icon_utils.dart';

class EntradasScreen extends StatefulWidget {
  final int ano;
  final String mes;

  const EntradasScreen({super.key, required this.ano, required this.mes});

  @override
  State<EntradasScreen> createState() => _EntradasScreenState();
}

class _EntradasScreenState extends State<EntradasScreen> {
  String _busca = "";
  List<String> _categoriasSelecionadas = [];

  // Mapeamento completo para garantir que todos os ícones apareçam
  final Map<String, IconData> _todosIcones = {
    // Ícones de Entradas / Trabalho
    'attach_money': Icons.attach_money,
    'monetization_on': Icons.monetization_on,
    'work': Icons.work,
    'trending_up': Icons.trending_up,
    'payments': Icons.payments,
    'account_balance': Icons.account_balance,
    'stars': Icons.stars,
    'category': Icons.category, // O de formas geométricas que faltava!

    // Ícones de Saídas / Contas
    'shopping_cart': Icons.shopping_cart,
    'house': Icons.house,
    'directions_car': Icons.directions_car,
    'restaurant': Icons.restaurant,
    'receipt_long': Icons.receipt_long,
    'electric_bolt': Icons.electric_bolt,
    'water_drop': Icons.water_drop,
    'school': Icons.school,
    'medical_services': Icons.medical_services,
    'inventory': Icons.inventory,

    // Ícones de Investimento / Reserva
    'savings': Icons.savings,
    'account_balance_wallet': Icons.account_balance_wallet,
    'redeem': Icons.redeem,
    'diamond': Icons.diamond,

    // Outros
    'more_horiz': Icons.more_horiz,
    'credit_card': Icons.credit_card,
  };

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
          "Minhas Entradas - ${widget.mes}",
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
        bottom: false, // Deixamos o rodapé encostar no final
        child: Column(
          children: [
            // BARRA DE PESQUISA
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: TextField(
                onChanged: (value) => setState(() => _busca = value.toLowerCase()),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Pesquisar...",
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

            // LISTA DE ENTRADAS
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('movimentacoes')
                    .where('ano', isEqualTo: widget.ano)
                    .where('mes_nome', isEqualTo: widget.mes.toUpperCase())
                    .where('tipo_fluxo', isEqualTo: 'entrada')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                  var docs = snapshot.data!.docs.where((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    String descricao = (data['descricao'] ?? "").toString().toLowerCase();
                    String categoria = data['categoria'] ?? "";
                    return descricao.contains(_busca) &&
                        (_categoriasSelecionadas.isEmpty || _categoriasSelecionadas.contains(categoria));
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
                            return _buildCardEntrada(data, docs[index].id);
                          },
                        )
                      ),

                      // RODAPÉ PRETO (Conforme o print)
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
                              "R\$ ${totalVisivel.toStringAsFixed(2).replaceAll('.', ',')}",
                              style: const TextStyle(color: Color(0xFF81C784), fontSize: 26, fontWeight: FontWeight.bold),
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
      // BOTÃO ADICIONAR: Verde, Estendido, Canto Inferior Direito, acima do rodapé
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70), // Ajuste para ficar acima do rodapé
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CadastrarEntradaScreen(ano: widget.ano, mes: widget.mes),
              ),
            );
          },
          backgroundColor: const Color(0xFF81C784),
          icon: const Icon(Icons.add, color: Colors.black),
          label: const Text("Adicionar", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildCardEntrada(Map<String, dynamic> data, String id) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF81C784).withOpacity(0.1),
            child: Icon(
              AppIcons.getIcon(
                  data['icone_nome'] ?? data['icone'] ?? data['categoria_icone']
              ),
              color: const Color(0xFF81C784),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data['descricao'] ?? "", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                Text("${data['categoria']}", style: const TextStyle(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "R\$ ${data['valor'].toStringAsFixed(2).replaceAll('.', ',')}",
                style: const TextStyle(color: Color(0xFF81C784), fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_note, color: Colors.blueAccent, size: 28),
                    onPressed: () {
                      // Navega para edição passando os dados atuais e o ID
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CadastrarEntradaScreen(
                            ano: widget.ano,
                            mes: widget.mes,
                            dadosEdicao: data,
                            idDocumento: id,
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
        title: const Text("Excluir Entrada", style: TextStyle(color: Colors.white)),
        content: Text("Tem certeza que deseja excluir '$descricao'?", style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Colors.white38)),
          ),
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

  void _abrirFiltroCategorias() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: const Color(0xFF1F1F1F),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                title: const Text("Filtrar por Categoria", style: TextStyle(color: Colors.white)),
                content: SizedBox(
                  width: double.maxFinite,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('categorias')
                        .where('tipo', isEqualTo: 'entrada')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                      var categorias = snapshot.data!.docs;

                      return ListView(
                        shrinkWrap: true,
                        children: categorias.map((doc) {
                          String nome = doc['nome'];
                          // BUSCAMOS O ÍCONE REAL DA CATEGORIA NO BANCO
                          String iconeNome = doc['icone'] ?? 'attach_money';
                          bool selecionado = _categoriasSelecionadas.contains(nome);

                          return CheckboxListTile(
                            title: Text(nome, style: const TextStyle(color: Colors.white)),
                            // AQUI: Usamos o mapa para exibir o ícone correto
                            secondary: Icon(
                                AppIcons.getIcon(iconeNome),
                                color: const Color(0xFF81C784)
                            ),
                            value: selecionado,
                            activeColor: const Color(0xFF81C784),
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
                    child: const Text("Limpar Tudo", style: TextStyle(color: Colors.white38)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {});
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF81C784)),
                    child: const Text("Aplicar", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
                ],
              );
            }
        );
      },
    );
  }
}