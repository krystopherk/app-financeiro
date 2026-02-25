import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CriptoScreen extends StatefulWidget {
  const CriptoScreen({super.key});

  @override
  State<CriptoScreen> createState() => _CriptoScreenState();
}

class _CriptoScreenState extends State<CriptoScreen> {
  // Variáveis para armazenar os preços reais
  String btcPrice = "Carregando...";
  String ethPrice = "Carregando...";
  String usdPrice = "Carregando...";

  String btcVar = "0.0%";
  String ethVar = "0.0%";
  String usdVar = "0.0%";

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _atualizarPrecos(); // Busca os preços assim que a tela abre
  }

  Future<void> _atualizarPrecos() async {
    setState(() => isLoading = true);

    try {
      // 1. Busca Criptos na CoinGecko (BTC e ETH)
      final responseCripto = await http.get(Uri.parse(
          'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum&vs_currencies=brl&include_24hr_change=true'));

      // 2. Busca Dólar na AwesomeAPI (Mais rápida para câmbio)
      final responseDolar = await http.get(Uri.parse(
          'https://economia.awesomeapi.com.br/last/USD-BRL'));

      if (responseCripto.statusCode == 200 && responseDolar.statusCode == 200) {
        var dadosCripto = json.decode(responseCripto.body);
        var dadosDolar = json.decode(responseDolar.body);

        setState(() {
          // Bitcoin
          btcPrice = "R\$ ${dadosCripto['bitcoin']['brl'].toStringAsFixed(2).replaceAll('.', ',')}";
          btcVar = "${dadosCripto['bitcoin']['brl_24h_change'].toStringAsFixed(2)}%";

          // Ethereum
          ethPrice = "R\$ ${dadosCripto['ethereum']['brl'].toStringAsFixed(2).replaceAll('.', ',')}";
          ethVar = "${dadosCripto['ethereum']['brl_24h_change'].toStringAsFixed(2)}%";

          // Dólar
          double dolarValor = double.parse(dadosDolar['USDBRL']['bid']);
          double dolarVar = double.parse(dadosDolar['USDBRL']['pctChange']);
          usdPrice = "R\$ ${dolarValor.toStringAsFixed(2).replaceAll('.', ',')}";
          usdVar = "${dolarVar.toStringAsFixed(2)}%";

          isLoading = false;
        });

        // Aviso de sucesso
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Preços atualizados com sucesso!"),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Erro ao conectar com o servidor.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Minhas Criptos", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.blueAccent),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: isLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blueAccent))
                : const Icon(Icons.refresh, color: Colors.blueAccent),
            onPressed: isLoading ? null : _atualizarPrecos,
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: ListView(
          children: [
            const SizedBox(height: 10),
            _buildCriptoCard(
              nome: "Bitcoin",
              sigla: "BITCOIN",
              valor: btcPrice,
              variacao: btcVar,
              isPositive: !btcVar.contains('-'),
              corIcone: Colors.orangeAccent,
              assetIcon: Icons.currency_bitcoin,
            ),
            _buildCriptoCard(
              nome: "Ethereum",
              sigla: "ETHEREUM",
              valor: ethPrice,
              variacao: ethVar,
              isPositive: !ethVar.contains('-'),
              corIcone: Colors.deepPurpleAccent,
              assetIcon: Icons.token_outlined,
            ),
            _buildCriptoCard(
              nome: "Dólar (USDT)",
              sigla: "TETHER",
              valor: usdPrice,
              variacao: usdVar,
              isPositive: !usdVar.contains('-'),
              corIcone: Colors.greenAccent,
              assetIcon: Icons.monetization_on_outlined,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCriptoCard({
    required String nome,
    required String sigla,
    required String valor,
    required String variacao,
    required bool isPositive,
    required Color corIcone,
    required IconData assetIcon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: corIcone.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(assetIcon, color: corIcone, size: 28),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
                Text(sigla, style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(valor, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              Text(variacao, style: TextStyle(color: isPositive ? Colors.greenAccent : Colors.redAccent, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}