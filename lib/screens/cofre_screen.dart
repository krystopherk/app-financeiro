import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class CofreScreen extends StatefulWidget {
  const CofreScreen({super.key});

  @override
  State<CofreScreen> createState() => _CofreScreenState();
}

class _CofreScreenState extends State<CofreScreen> {
  String _busca = "";
  String _mesFiltro = "TODOS"; // Filtro inicial

  final List<String> _meses = [
    "TODOS", "JANEIRO", "FEVEREIRO", "MARÇO", "ABRIL", "MAIO", "JUNHO",
    "JULHO", "AGOSTO", "SETEMBRO", "OUTUBRO", "NOVEMBRO", "DEZEMBRO"
  ];

  final Color _corEntradaCofre = const Color(0xFF4DB6AC);
  final Color _corSaidaCofre = const Color(0xFFFFB74D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Meu Patrimônio", style: TextStyle(color: Colors.white)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.blueAccent),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // 1. CARD DE SALDO ACUMULADO (Sempre mostra o total geral)
          _buildCardSaldoTotal(),

          const SizedBox(height: 20),

          // 2. BARRA DE PESQUISA E FILTRO DE MÊS
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                // Pesquisa por descrição
                Expanded(
                  child: TextField(
                    onChanged: (val) => setState(() => _busca = val.toLowerCase()),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Pesquisar...",
                      hintStyle: const TextStyle(color: Colors.white24),
                      prefixIcon: const Icon(Icons.search, color: Colors.white24),
                      filled: true,
                      fillColor: const Color(0xFF1F1F1F),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Botão de Filtro de Mês
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1F1F),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.calendar_month, color: Colors.blueAccent),
                    onPressed: _abrirSeletorMes,
                  ),
                ),
              ],
            ),
          ),

          // Exibe qual mês está filtrado (se não for TODOS)
          // Exibe qual mês está filtrado (se não for TODOS)
          // Exibe qual mês está filtrado (se não for TODOS)
          if (_mesFiltro != "TODOS")
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 5),
              child: Chip(
                label: Text(
                    _mesFiltro,
                    style: const TextStyle(
                        color: Colors.black87, // <--- TEXTO ESCURO PARA MELHOR LER
                        fontSize: 12,
                        fontWeight: FontWeight.bold
                    )
                ),
                backgroundColor: Colors.blueAccent.withOpacity(0.5), // Fundo um pouco mais forte
                deleteIcon: const Icon(Icons.close, size: 16, color: Colors.black54), // Ícone também escuro
                onDeleted: () => setState(() => _mesFiltro = "TODOS"),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Colors.blueAccent, width: 1),
                ),
              ),
            ),

          const SizedBox(height: 15),

          // 3. LISTA DE MOVIMENTAÇÕES FILTRADAS
          Expanded(
            child: _buildListaHistorico(),
          ),
        ],
      ),
    );
  }

  Widget _buildCardSaldoTotal() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('movimentacoes').snapshots(),
      builder: (context, snapshot) {
        double total = 0;
        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            if (data['categoria'].toString().toUpperCase().contains('INVEST')) {
              double valor = (data['valor'] ?? 0).toDouble();
              data['tipo_fluxo'] == 'saida' ? total += valor : total -= valor;
            }
          }
        }
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
          padding: const EdgeInsets.all(30),
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF00695C), Color(0xFF4DB6AC)]),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            children: [
              const Text("Total Guardado", style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 5),
              Text(
                "R\$ ${total.toStringAsFixed(2).replaceAll('.', ',')}",
                style: const TextStyle(color: Colors.white, fontSize: 35, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListaHistorico() {
    return StreamBuilder<QuerySnapshot>(
      // Mudança: Tiramos o 'where' e o 'orderBy' daqui para evitar o erro de índice
      stream: FirebaseFirestore.instance.collection('movimentacoes').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Erro: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Agora filtramos TUDO manualmente no Flutter
        var docs = snapshot.data!.docs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;

          // 1. Filtro de Categoria (Só Investimentos)
          String categoria = (data['categoria'] ?? "").toString().toUpperCase();
          if (!categoria.contains('INVEST')) return false;

          // 2. Filtro de Busca por descrição
          String desc = (data['descricao'] ?? "").toString().toLowerCase();
          bool bateBusca = desc.contains(_busca);

          // 3. Filtro de Mês
          String mesDoc = (data['mes_nome'] ?? "").toString().toUpperCase();
          bool bateMes = _mesFiltro == "TODOS" || mesDoc == _mesFiltro;

          return bateBusca && bateMes;
        }).toList();

        // Ordenamos por data manualmente (Descendente - mais novo primeiro)
        docs.sort((a, b) {
          Timestamp dateA = a['data'] ?? Timestamp.now();
          Timestamp dateB = b['data'] ?? Timestamp.now();
          return dateB.compareTo(dateA);
        });

        if (docs.isEmpty) {
          return const Center(child: Text("Nenhum registro encontrado.", style: TextStyle(color: Colors.white24)));
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            bool isAporte = data['tipo_fluxo'] == 'saida';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F1F),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  Icon(isAporte ? Icons.add_circle : Icons.remove_circle,
                      color: isAporte ? _corEntradaCofre : _corSaidaCofre),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['descricao'] ?? "Investimento",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        Text(DateFormat('dd/MM/yy').format((data['data'] as Timestamp).toDate()),
                            style: const TextStyle(color: Colors.white38, fontSize: 12)),
                      ],
                    ),
                  ),
                  Text(
                    "R\$ ${data['valor'].toStringAsFixed(2).replaceAll('.', ',')}",
                    style: TextStyle(color: isAporte ? _corEntradaCofre : _corSaidaCofre, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _abrirSeletorMes() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F1F1F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => ListView.builder(
        itemCount: _meses.length,
        itemBuilder: (context, index) => ListTile(
          title: Text(_meses[index],
              style: TextStyle(color: _mesFiltro == _meses[index] ? Colors.blueAccent : Colors.white)),
          onTap: () {
            setState(() => _mesFiltro = _meses[index]);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}