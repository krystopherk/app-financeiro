import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

import 'entradas_screen.dart';
import 'contas_fixas_screen.dart';
import 'gastos_variaveis_screen.dart';
import 'investimentos_mes_screen.dart';

class CompiladoMesScreen extends StatelessWidget {
  final int ano;
  final String mes;

  const CompiladoMesScreen({super.key, required this.ano, required this.mes});

  Future<void> _gerarRelatorioPDF(BuildContext context) async {
    final pdf = pw.Document();
    final NumberFormat formatter = NumberFormat.simpleCurrency(locale: 'pt_BR');

    // Busca os dados do mês
    final snapshot = await FirebaseFirestore.instance
        .collection('movimentacoes')
        .where('ano', isEqualTo: ano)
        .where('mes_nome', isEqualTo: mes.toUpperCase())
        .get();

    double totalEntradas = 0;
    double totalFixas = 0;
    double totalVariaveis = 0;
    double totalAportes = 0;
    double totalResgates = 0;

    List<Map<String, dynamic>> entradas = [];
    List<Map<String, dynamic>> fixas = [];
    List<Map<String, dynamic>> variaveis = [];
    List<Map<String, dynamic>> cofre = [];

    for (var doc in snapshot.docs) {
      var d = doc.data();
      double valor = (d['valor'] ?? 0).toDouble();
      String tipo = d['tipo_fluxo'] ?? '';
      String categoria = (d['categoria'] ?? '').toString();
      String subtipo = d['subtipo'] ?? '';
      String dataStr = d['data'] != null ? DateFormat('dd/MM/yy').format((d['data'] as Timestamp).toDate()) : '--';

      var item = {'desc': d['descricao'] ?? 'Sem descrição', 'valor': valor, 'data': dataStr};

      bool isInvest = categoria.toUpperCase() == 'INVESTIMENTO' || subtipo == 'investimento';

      if (tipo == 'entrada') {
        if (isInvest) {
          totalResgates += valor;
          cofre.add({...item, 'tipo': 'RESGATE'});
        } else {
          totalEntradas += valor;
          entradas.add(item);
        }
      } else {
        if (isInvest) {
          totalAportes += valor;
          cofre.add({...item, 'tipo': 'APORTE'});
        } else if (subtipo == 'fixa' || categoria.toUpperCase() == 'CONTAS FIXAS') {
          totalFixas += valor;
          fixas.add(item);
        } else {
          totalVariaveis += valor;
          variaveis.add(item);
        }
      }
    }

    double investidoLiquido = totalAportes - totalResgates;
    double saldoFinal = (totalEntradas + totalResgates) - (totalFixas + totalVariaveis + totalAportes);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(35),
        build: (pw.Context context) => [
          // CABEÇALHO
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text("FECHAMENTO FINANCEIRO", style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey900)),
                  pw.Text("$mes / $ano", style: pw.TextStyle(fontSize: 14, color: PdfColors.blueGrey)),
                ],
              ),
              pw.Text(DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()), style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.blueGrey100),
          pw.SizedBox(height: 15),

          // CARD DE RESUMO (Clean)
          pw.Container(
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey200),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _buildPdfStat("Entradas", formatter.format(totalEntradas), PdfColors.green700),
                _buildPdfStat("Despesas", formatter.format(totalFixas + totalVariaveis), PdfColors.red700),
                _buildPdfStat("Investido", formatter.format(investidoLiquido), PdfColors.cyan700),
                _buildPdfStat("Saldo Final", formatter.format(saldoFinal), saldoFinal >= 0 ? PdfColors.blue700 : PdfColors.red700),
              ],
            ),
          ),
          pw.SizedBox(height: 25),

          // SEÇÃO: ENTRADAS
          _buildSectionHeader("ENTRADAS DO MÊS"),
          _buildSimpleTable(entradas, formatter, "Nenhuma entrada registrada."),
          pw.SizedBox(height: 20),

          // SEÇÃO: CONTAS FIXAS
          _buildSectionHeader("CONTAS FIXAS"),
          _buildSimpleTable(fixas, formatter, "Nenhuma conta fixa registrada."),
          pw.SizedBox(height: 20),

          // SEÇÃO: GASTOS VARIÁVEIS
          _buildSectionHeader("GASTOS VARIÁVEIS"),
          _buildSimpleTable(variaveis, formatter, "Nenhum gasto variável registrado."),
          pw.SizedBox(height: 20),

          // SEÇÃO: COFRE
          _buildSectionHeader("COFRE (INVESTIMENTOS)"),
          if (cofre.isEmpty)
            pw.Padding(padding: const pw.EdgeInsets.only(left: 5), child: pw.Text("Nenhuma movimentação no cofre.", style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 10)))
          else
            pw.TableHelper.fromTextArray(
              headers: ['Data', 'Descricao', 'Tipo', 'Valor'],
              data: cofre.map((i) => [i['data'], i['desc'], i['tipo'], formatter.format(i['valor'])]).toList(),
              border: pw.TableBorder.all(color: PdfColors.grey200),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              cellAlignments: {3: pw.Alignment.centerRight},
            ),
          pw.SizedBox(height: 5),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text("Resumo Cofre: ${formatter.format(investidoLiquido)}", style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

// MÉTODOS DE ESTILIZAÇÃO PADRONIZADA
  pw.Widget _buildSectionHeader(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8, left: 2),
      child: pw.Text(title, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey800)),
    );
  }

  pw.Widget _buildSimpleTable(List<Map<String, dynamic>> dados, NumberFormat formatter, String msgVazio) {
    if (dados.isEmpty) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(left: 5),
        child: pw.Text(msgVazio, style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 10)),
      );
    }
    return pw.TableHelper.fromTextArray(
      headers: ['Data', 'Descricao', 'Valor'],
      data: dados.map((i) => [i['data'], i['desc'], formatter.format(i['valor'])]).toList(),
      border: pw.TableBorder.all(color: PdfColors.grey200),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      cellAlignments: {2: pw.Alignment.centerRight},
      cellPadding: const pw.EdgeInsets.all(5),
    );
  }

  pw.Widget _buildPdfStat(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text("${mes[0]}${mes.substring(1).toLowerCase()} $ano", style: const TextStyle(color: Colors.white)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.blueAccent),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
            onPressed: () => _gerarRelatorioPDF(context),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('movimentacoes')
            .where('ano', isEqualTo: ano)
            .where('mes_nome', isEqualTo: mes.toUpperCase())
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
          }

          double totalEntradasReais = 0;
          double totalFixas = 0;
          double totalVariaveis = 0;
          double totalAportesCofre = 0;
          double totalResgatesCofre = 0;
          Map<String, double> gastosPorCategoria = {};

          if (snapshot.hasData) {
            for (var doc in snapshot.data!.docs) {
              var data = doc.data() as Map<String, dynamic>;
              double valor = (data['valor'] ?? 0).toDouble();
              String tipoFluxo = data['tipo_fluxo'] ?? '';
              String categoria = (data['categoria'] ?? '').toString();
              String subtipo = data['subtipo'] ?? '';

              bool isInvest = categoria.toUpperCase() == 'INVESTIMENTO' || subtipo == 'investimento';

              if (tipoFluxo == 'entrada') {
                if (isInvest) {
                  totalResgatesCofre += valor;
                } else {
                  totalEntradasReais += valor;
                }
              } else {
                if (isInvest) {
                  totalAportesCofre += valor;
                } else {
                  if (subtipo == 'fixa' || categoria.toUpperCase() == 'CONTAS FIXAS') {
                    totalFixas += valor;
                  } else {
                    totalVariaveis += valor;
                  }
                  gastosPorCategoria.update(categoria, (existente) => existente + valor, ifAbsent: () => valor);
                }
              }
            }
          }

          double investidoLiquidoMes = totalAportesCofre - totalResgatesCofre;
          if (investidoLiquidoMes > 0) gastosPorCategoria["Investimento"] = investidoLiquidoMes;
          double balanco = (totalEntradasReais + totalResgatesCofre) - (totalFixas + totalVariaveis + totalAportesCofre);
          double totalGrafico = totalFixas + totalVariaveis + (investidoLiquidoMes > 0 ? investidoLiquidoMes : 0);

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCardBalanco(balanco),
                const SizedBox(height: 30),
                const Text("Gastos por Categoria", style: TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 15),
                _buildGraficoCategorias(gastosPorCategoria, totalGrafico),
                const SizedBox(height: 30),
                const Text("Investimento do Mês", style: TextStyle(color: Colors.white70, fontSize: 16)),
                _buildCardDetalhe("Total Investido (Líquido)", investidoLiquidoMes, Icons.savings, Colors.cyanAccent, onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => InvestimentosMesScreen(ano: ano, mes: mes)));
                }),
                const SizedBox(height: 30),
                const Text("Detalhamento", style: TextStyle(color: Colors.white70, fontSize: 16)),
                _buildCardDetalhe("Entradas Reais", totalEntradasReais, Icons.arrow_upward, const Color(0xFF81C784), onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => EntradasScreen(ano: ano, mes: mes)));
                }),
                _buildCardDetalhe("Contas Fixas", totalFixas, Icons.push_pin_outlined, Colors.redAccent, onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => ContasFixasScreen(ano: ano, mes: mes)));
                }),
                _buildCardDetalhe("Gastos Variáveis", totalVariaveis, Icons.shopping_cart_outlined, Colors.orangeAccent, onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => GastosVariaveisScreen(ano: ano, mes: mes)));
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- WIDGETS DE UI DO APP (GRÁFICO, CARDS, ETC) ---

  Widget _buildGraficoCategorias(Map<String, double> categorias, double total) {
    if (total <= 0) {
      return Container(
        height: 200, width: double.infinity,
        decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(20)),
        child: const Center(child: Text("Sem gastos registrados", style: TextStyle(color: Colors.white24))),
      );
    }
    List<Color> cores = [Colors.blueAccent, Colors.redAccent, Colors.orangeAccent, Colors.greenAccent, Colors.purpleAccent, Colors.cyanAccent];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          SizedBox(height: 180, child: PieChart(PieChartData(sectionsSpace: 3, centerSpaceRadius: 40, sections: categorias.entries.map((entry) {
            int index = categorias.keys.toList().indexOf(entry.key);
            return PieChartSectionData(value: entry.value, color: entry.key == "Investimento" ? Colors.cyanAccent : cores[index % cores.length], radius: 20, title: "");
          }).toList()))),
          const SizedBox(height: 25),
          Column(children: categorias.entries.map((entry) {
            int index = categorias.keys.toList().indexOf(entry.key);
            Color cor = entry.key == "Investimento" ? Colors.cyanAccent : cores[index % cores.length];
            double perc = (entry.value / total) * 100;
            return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: cor, shape: BoxShape.circle)),
              const SizedBox(width: 12),
              Expanded(child: Text(entry.key, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500))),
              Text("R\$ ${entry.value.toStringAsFixed(2).replaceAll('.', ',')} (${perc.toStringAsFixed(0)}%)", style: const TextStyle(color: Colors.white60, fontSize: 13)),
            ]));
          }).toList()),
        ],
      ),
    );
  }

  Widget _buildCardBalanco(double valor) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(color: const Color(0xFF121212), borderRadius: BorderRadius.circular(20), border: Border.all(color: valor >= 0 ? Colors.greenAccent.withOpacity(0.3) : Colors.redAccent.withOpacity(0.3), width: 1.5)),
      child: Column(children: [
        const Text("Balanço Disponível", style: TextStyle(color: Colors.white60, fontSize: 16)),
        const SizedBox(height: 10),
        Text("R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}", style: TextStyle(color: valor >= 0 ? const Color(0xFF81C784) : Colors.redAccent, fontSize: 40, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(valor >= 0 ? "Saldo Positivo" : "Saldo Negativo", style: TextStyle(color: valor >= 0 ? Colors.greenAccent : Colors.redAccent, fontSize: 14)),
      ]),
    );
  }

  Widget _buildCardDetalhe(String titulo, double valor, IconData icone, Color cor, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 15), padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: const TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 10),
            Text("R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}", style: TextStyle(color: cor, fontSize: 24, fontWeight: FontWeight.bold)),
          ])),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)), child: Icon(icone, color: Colors.white38, size: 28)),
          const SizedBox(width: 10),
          const Icon(Icons.arrow_forward_ios, color: Colors.white10, size: 14),
        ]),
      ),
    );
  }
}