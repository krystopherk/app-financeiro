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

  // --- FUNÇÃO PARA GERAR O PDF MENSAL AGRUPADO POR CATEGORIA ---
  Future<void> _gerarRelatorioPDF(BuildContext context) async {
    final pdf = pw.Document();
    final NumberFormat formatter = NumberFormat.simpleCurrency(locale: 'pt_BR');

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

    // Mapas para agrupar valores exclusivamente por CATEGORIA
    Map<String, double> mapFixas = {};
    Map<String, double> mapVariaveis = {};
    Map<String, double> mapEntradas = {};

    for (var doc in snapshot.docs) {
      var d = doc.data();
      double valor = (d['valor'] ?? 0).toDouble();
      String tipo = d['tipo_fluxo'] ?? '';
      String categoria = (d['categoria'] ?? 'OUTROS').toString().toUpperCase();
      String subtipo = d['subtipo'] ?? '';

      bool isInvest = categoria.contains('INVESTIMENTO') || subtipo == 'investimento';

      if (tipo == 'entrada') {
        if (isInvest) {
          totalResgates += valor;
        } else {
          totalEntradas += valor;
          // Agrupando Entradas por CATEGORIA
          mapEntradas.update(categoria, (v) => v + valor, ifAbsent: () => valor);
        }
      } else {
        if (isInvest) {
          totalAportes += valor;
        } else if (subtipo == 'fixa' || categoria == 'CONTAS FIXAS') {
          totalFixas += valor;
          mapFixas.update(categoria, (v) => v + valor, ifAbsent: () => valor);
        } else {
          totalVariaveis += valor;
          mapVariaveis.update(categoria, (v) => v + valor, ifAbsent: () => valor);
        }
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => [
          // 1. TÍTULO E RESUMO
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text("RELATÓRIO FINANCEIRO", style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
                pw.Text("${mes.toUpperCase()} $ano", style: const pw.TextStyle(fontSize: 16, color: PdfColors.grey700)),
                pw.SizedBox(height: 5),
                pw.Divider(thickness: 1, color: PdfColors.black),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.black, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildPdfResumoItem("ENTRADAS", formatter.format(totalEntradas), PdfColors.green700),
                _buildPdfResumoItem("DESPESAS", formatter.format(totalFixas + totalVariaveis), PdfColors.red700),
                _buildPdfResumoItem("INVESTIDO", formatter.format(totalAportes - totalResgates), PdfColors.blue700),
                _buildPdfResumoItem("SALDO FINAL", formatter.format(totalEntradas + totalResgates - (totalFixas + totalVariaveis + totalAportes)), PdfColors.black),
              ],
            ),
          ),
          pw.SizedBox(height: 25),

          // TABELAS AGRUPADAS POR CATEGORIA
          _buildTabelaCategoria("1. ORIGEM DAS ENTRADAS", PdfColors.green800, mapEntradas, totalEntradas, formatter, "% DAS ENTRADAS"),
          pw.SizedBox(height: 20),

          _buildTabelaCategoria("2. CONTAS FIXAS", PdfColors.blueGrey900, mapFixas, totalFixas, formatter, "% DAS FIXAS"),
          pw.SizedBox(height: 20),

          _buildTabelaCategoria("3. GASTOS VARIÁVEIS", PdfColors.blueGrey700, mapVariaveis, totalVariaveis, formatter, "% DOS VARIÁVEIS"),
          pw.SizedBox(height: 20),

          // 4. MOVIMENTAÇÃO DO COFRE
          _buildHeaderBloco("4. MOVIMENTAÇÃO DO COFRE", PdfColors.blue700),
          pw.Container(
            decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.black, width: 1)),
            child: pw.Column(
              children: [
                _buildLinhaCofre("Novos Depósitos:", formatter.format(totalAportes), PdfColors.green700),
                pw.Divider(height: 1, color: PdfColors.black),
                _buildLinhaCofre("Resgates:", formatter.format(totalResgates), PdfColors.red700),
                pw.Container(height: 1, color: PdfColors.black),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(8),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text("SALDO LÍQUIDO DO MÊS:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                      pw.Text(formatter.format(totalAportes - totalResgates), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.blue700, fontSize: 10)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          pw.Spacer(),
          pw.Center(child: pw.Text("Gerado pelo App Finanças", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500))),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'Relatorio_Financeiro_${mes.toUpperCase()}_$ano.pdf',
    );
  }

  // --- COMPONENTES AUXILIARES PDF ---

  pw.Widget _buildPdfResumoItem(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }

  pw.Widget _buildHeaderBloco(String titulo, PdfColor cor) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      color: cor,
      child: pw.Text(titulo, style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 11)),
    );
  }

  pw.Widget _buildTabelaCategoria(String titulo, PdfColor cor, Map<String, double> dados, double total, NumberFormat fmt, String labelPct) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildHeaderBloco(titulo, cor),
        if (dados.isEmpty)
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.black)),
            child: pw.Text("Nenhum registro encontrado.", style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
          )
        else
          pw.TableHelper.fromTextArray(
            headers: ['CATEGORIA', 'VALOR TOTAL', labelPct],
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FixedColumnWidth(100),
              2: const pw.FixedColumnWidth(80),
            },
            data: dados.entries.map((e) => [
              e.key,
              fmt.format(e.value),
              "${((e.value / (total == 0 ? 1 : total)) * 100).toStringAsFixed(1)}%"
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            border: pw.TableBorder.all(color: PdfColors.black, width: 1),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight
            },
          ),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(top: 5),
            child: pw.Text("TOTAL: ${fmt.format(total)}", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildLinhaCofre(String label, String valor, PdfColor cor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
          pw.Text(valor, style: pw.TextStyle(fontSize: 10, color: cor, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  // --- UI DO APP (Cards e Gráfico) ---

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
                if (isInvest) totalResgatesCofre += valor;
                else totalEntradasReais += valor;
              } else {
                if (isInvest) totalAportesCofre += valor;
                else {
                  if (subtipo == 'fixa' || categoria.toUpperCase() == 'CONTAS FIXAS') totalFixas += valor;
                  else totalVariaveis += valor;
                  gastosPorCategoria.update(categoria, (v) => v + valor, ifAbsent: () => valor);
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

  Widget _buildGraficoCategorias(Map<String, double> categorias, double total) {
    if (total <= 0) return Container(height: 150, alignment: Alignment.center, child: const Text("Sem dados", style: TextStyle(color: Colors.white24)));
    List<Color> cores = [Colors.blueAccent, Colors.redAccent, Colors.orangeAccent, Colors.greenAccent, Colors.purpleAccent, Colors.cyanAccent];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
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
            Expanded(child: Text(entry.key, style: const TextStyle(color: Colors.white, fontSize: 14))),
            Text("R\$ ${entry.value.toStringAsFixed(2).replaceAll('.', ',')} (${perc.toStringAsFixed(2)}%)", style: const TextStyle(color: Colors.white60, fontSize: 13)),
          ]));
        }).toList()),
      ]),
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