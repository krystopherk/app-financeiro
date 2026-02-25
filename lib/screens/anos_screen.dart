import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'gerenciar_categorias_screen.dart';
import 'meses_screen.dart';
import 'cofre_screen.dart';
import 'cripto_screen.dart';

class AnosScreen extends StatefulWidget {
  const AnosScreen({super.key});

  @override
  State<AnosScreen> createState() => _AnosScreenState();
}

class _AnosScreenState extends State<AnosScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<int> _gerarAnosBase() {
    int anoAtual = DateTime.now().year;
    return List.generate(6, (index) => anoAtual + index);
  }

  @override
  Widget build(BuildContext context) {
    double paddingBottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF121212),
      drawer: _buildDrawer(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.blueAccent),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text(
          "Minhas Finanças",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.currency_bitcoin, color: Colors.amberAccent, size: 30),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CriptoScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('movimentacoes').snapshots(),
              builder: (context, snapshot) {
                List<int> anosParaExibir = _gerarAnosBase();
                Map<int, double> saldosPorAno = {};

                if (snapshot.hasData) {
                  for (var doc in snapshot.data!.docs) {
                    var d = doc.data() as Map<String, dynamic>;
                    int anoMov = d['ano'] as int;
                    double valor = (d['valor'] ?? 0).toDouble();
                    String tipo = d['tipo_fluxo'] ?? '';

                    // Adiciona o ano na lista caso não esteja lá
                    if (!anosParaExibir.contains(anoMov)) {
                      anosParaExibir.add(anoMov);
                    }

                    // Calcula o saldo (Entrada soma, Saída subtrai)
                    double impacto = (tipo == 'entrada') ? valor : -valor;
                    saldosPorAno.update(anoMov, (v) => v + impacto, ifAbsent: () => impacto);
                  }
                  anosParaExibir.sort((a, b) => a.compareTo(b));
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: ListView.builder(
                    itemCount: anosParaExibir.length,
                    padding: const EdgeInsets.only(bottom: 80),
                    itemBuilder: (context, index) {
                      int ano = anosParaExibir[index];
                      double saldo = saldosPorAno[ano] ?? 0.0;
                      // AGORA PASSAMOS OS 3 ARGUMENTOS CORRETAMENTE
                      return _buildCardAno(context, ano, saldo);
                    },
                  ),
                );
              },
            ),

            Positioned(
              bottom: paddingBottom > 0 ? 10 : 30,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 180,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CofreScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF42A5F5).withOpacity(0.7),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    icon: const Icon(Icons.savings, color: Colors.white),
                    label: const Text("Meu Cofre", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // WIDGET ATUALIZADO COM EXIBIÇÃO DE SALDO
  Widget _buildCardAno(BuildContext context, int ano, double saldo) {
    int anoSistema = DateTime.now().year;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MesesScreen(ano: ano)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F1F),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: ano == anoSistema ? Colors.blueAccent : Colors.blueAccent.withOpacity(0.4),
            width: ano == anoSistema ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_month, color: Colors.white38, size: 28),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$ano",
                    style: TextStyle(
                      color: ano == anoSistema ? Colors.blueAccent : Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    saldo >= 0
                        ? "Saldo: +R\$ ${saldo.toStringAsFixed(2).replaceAll('.', ',')}"
                        : "Saldo: -R\$ ${saldo.abs().toStringAsFixed(2).replaceAll('.', ',')}",
                    style: TextStyle(
                      color: saldo >= 0 ? Colors.greenAccent : Colors.redAccent,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF1F1F1F),
      child: Column(
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF121212)),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance_wallet, color: Colors.blueAccent, size: 40),
                  SizedBox(height: 10),
                  Text("Menu Principal", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          _buildDrawerItem(Icons.category, "Gerenciar Categorias", () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (context) => const GerenciarCategoriasScreen()));
          }),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.all(20.0),
            child: Text("v1.3.0 - Dashboard", style: TextStyle(color: Colors.white24, fontSize: 12)),
          )
        ],
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.blueAccent),
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
      onTap: onTap,
    );
  }
}