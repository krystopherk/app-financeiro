import 'package:flutter/material.dart';
import 'compilado_mes_screen.dart';
import 'compilado_anual_screen.dart';

class MesesScreen extends StatelessWidget {
  final int ano;

  const MesesScreen({super.key, required this.ano});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> meses = [
      {'sigla': 'JAN', 'nome': 'Janeiro'},
      {'sigla': 'FEV', 'nome': 'Fevereiro'},
      {'sigla': 'MAR', 'nome': 'Março'},
      {'sigla': 'ABR', 'nome': 'Abril'},
      {'sigla': 'MAI', 'nome': 'Maio'},
      {'sigla': 'JUN', 'nome': 'Junho'},
      {'sigla': 'JUL', 'nome': 'Julho'},
      {'sigla': 'AGO', 'nome': 'Agosto'},
      {'sigla': 'SET', 'nome': 'Setembro'},
      {'sigla': 'OUT', 'nome': 'Outubro'},
      {'sigla': 'NOV', 'nome': 'Novembro'},
      {'sigla': 'DEZ', 'nome': 'Dezembro'},
    ];

    int mesAtual = DateTime.now().month;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.blueAccent),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Meses de $ano",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // BOTÃO COMPILADO ANUAL
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 65, // Aumentado levemente para melhor toque
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CompiladoAnualScreen(ano: ano), // Passando o ano da tela
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent.withOpacity(0.15), // Azul sutil para o tema dark
                    foregroundColor: Colors.blueAccent, // Cor do texto e ícone
                    side: const BorderSide(color: Colors.blueAccent, width: 1), // Borda fina azul
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.auto_graph_rounded, size: 28),
                  label: const Text(
                    "COMPILADO ANUAL",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ),

            // GRADE DE MESES
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.builder(
                  itemCount: meses.length,
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 15,
                    crossAxisSpacing: 15,
                    childAspectRatio: 0.9,
                  ),
                  itemBuilder: (context, index) {
                    bool isCurrentMonth = (index + 1) == mesAtual && ano == DateTime.now().year;

                    return _buildCardMes(
                      context,
                      meses[index]['sigla']!,
                      meses[index]['nome']!,
                      isCurrentMonth,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardMes(BuildContext context, String sigla, String nome, bool isSelected) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CompiladoMesScreen(ano: ano, mes: nome),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F1F),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isSelected ? Colors.blueAccent : Colors.white.withOpacity(0.05),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              sigla,
              style: TextStyle(
                color: isSelected ? Colors.blueAccent : Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              nome,
              style: TextStyle(
                color: isSelected ? Colors.blueAccent.withOpacity(0.7) : Colors.white38,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}