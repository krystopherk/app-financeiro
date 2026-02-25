import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class CadastrarInvestimentoScreen extends StatefulWidget {
  final int ano;
  final String mes;
  final Map<String, dynamic>? dadosEdicao;
  final String? idDocumento;

  const CadastrarInvestimentoScreen({
    super.key,
    required this.ano,
    required this.mes,
    this.dadosEdicao,
    this.idDocumento,
  });

  @override
  State<CadastrarInvestimentoScreen> createState() => _CadastrarInvestimentoScreenState();
}

class _CadastrarInvestimentoScreenState extends State<CadastrarInvestimentoScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();

  DateTime _dataSelecionada = DateTime.now();
  String _tipoMovimentacao = 'saida'; // 'saida' = Aporte, 'entrada' = Resgate
  bool _isLoading = false;

  final Color _corCofre = const Color(0xFF4DB6AC); // Ciano padrão do seu cofre

  final List<String> _mesesDoAno = [
    "JANEIRO", "FEVEREIRO", "MARÇO", "ABRIL", "MAIO", "JUNHO",
    "JULHO", "AGOSTO", "SETEMBRO", "OUTUBRO", "NOVEMBRO", "DEZEMBRO"
  ];

  @override
  void initState() {
    super.initState();
    if (widget.dadosEdicao != null) {
      _valorController.text = widget.dadosEdicao!['valor'].toString();
      _descricaoController.text = widget.dadosEdicao!['descricao'];
      _tipoMovimentacao = widget.dadosEdicao!['tipo_fluxo'] ?? 'saida';
      _dataSelecionada = (widget.dadosEdicao!['data'] as Timestamp).toDate();
    } else {
      // Ajusta a data inicial para o mês que o usuário está visualizando
      int mesAlvo = _mesesDoAno.indexOf(widget.mes.toUpperCase()) + 1;
      _dataSelecionada = DateTime(widget.ano, mesAlvo, DateTime.now().day);
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      double valorBase = double.parse(_valorController.text.replaceAll(',', '.'));

      final dados = {
        'descricao': _descricaoController.text,
        'valor': valorBase,
        'categoria': 'INVESTIMENTO',
        'subtipo': 'investimento',
        'tipo_fluxo': _tipoMovimentacao,
        'data': Timestamp.fromDate(_dataSelecionada),
        'ano': _dataSelecionada.year,
        'mes_nome': _mesesDoAno[_dataSelecionada.month - 1],
        'pago': true,
        'icone_nome': 'savings',
      };

      if (widget.idDocumento == null) {
        await FirebaseFirestore.instance.collection('movimentacoes').add(dados);
      } else {
        await FirebaseFirestore.instance.collection('movimentacoes').doc(widget.idDocumento).update(dados);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.idDocumento == null ? "Novo Investimento" : "Editar Investimento",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.blueAccent),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SELETOR: APORTE OU RESGATE
              _buildLabel("Tipo de movimentação"),
              Row(
                children: [
                  _buildTipoCard("Aporte (Guardar)", 'saida', Icons.trending_up, const Color(0xFF81C784)),
                  const SizedBox(width: 15),
                  _buildTipoCard("Resgate (Retirar)", 'entrada', Icons.trending_down, const Color(0xFFFFB74D)),
                ],
              ),
              const SizedBox(height: 30),

              _buildLabel("Valor da operação"),
              TextFormField(
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                    color: _tipoMovimentacao == 'saida' ? const Color(0xFF81C784) : const Color(0xFFFFB74D),
                    fontSize: 36,
                    fontWeight: FontWeight.bold
                ),
                decoration: InputDecoration(
                  hintText: "0,00",
                  hintStyle: const TextStyle(color: Colors.white24),
                  prefixText: "R\$ ",
                  prefixStyle: TextStyle(
                      color: _tipoMovimentacao == 'saida' ? const Color(0xFF81C784) : const Color(0xFFFFB74D),
                      fontSize: 24
                  ),
                  border: InputBorder.none,
                ),
                validator: (value) => value!.isEmpty ? "Informe o valor" : null,
              ),
              const Divider(color: Colors.white12),
              const SizedBox(height: 25),

              _buildLabel("Descrição"),
              TextFormField(
                controller: _descricaoController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration("Ex: CDB Banco Inter, Poupança..."),
                validator: (value) => value!.isEmpty ? "Informe o que é" : null,
              ),
              const SizedBox(height: 25),

              _buildLabel("Data da operação"),
              InkWell(
                onTap: () async {
                  // 1. Descobrimos o índice do mês (ex: JANEIRO = 1)
                  int mesAlvo = _mesesDoAno.indexOf(widget.mes.toUpperCase()) + 1;

                  // 2. Definimos o primeiro e o último dia DESSE mês especificamente
                  DateTime primeiroDiaDoMes = DateTime(widget.ano, mesAlvo, 1);
                  DateTime ultimoDiaDoMes = DateTime(widget.ano, mesAlvo + 1, 0); // O dia 0 do mês seguinte é o último deste

                  final DateTime? selecionada = await showDatePicker(
                    context: context,
                    initialDate: _dataSelecionada,
                    // TRAVA O CALENDÁRIO AQUI:
                    firstDate: primeiroDiaDoMes,
                    lastDate: ultimoDiaDoMes,

                    // Estilização para combinar com seu tema escuro
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.dark(
                            primary: _corCofre, // Cor de destaque (Ciano)
                            onPrimary: Colors.black,
                            surface: const Color(0xFF1F1F1F),
                            onSurface: Colors.white,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (selecionada != null) setState(() => _dataSelecionada = selecionada);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
                  decoration: BoxDecoration(
                      color: const Color(0xFF1F1F1F),
                      borderRadius: BorderRadius.circular(15)
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                          DateFormat('dd/MM/yyyy').format(_dataSelecionada),
                          style: const TextStyle(color: Colors.white, fontSize: 16)
                      ),
                      const Icon(Icons.calendar_month, color: Colors.blueAccent),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 50),

              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _salvar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _corCofre,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text(
                    "CONFIRMAR INVESTIMENTO",
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTipoCard(String titulo, String tipo, IconData icone, Color cor) {
    bool selecionado = _tipoMovimentacao == tipo;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tipoMovimentacao = tipo),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            color: selecionado ? cor.withOpacity(0.2) : const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: selecionado ? cor : Colors.transparent, width: 2),
          ),
          child: Column(
            children: [
              Icon(icone, color: selecionado ? cor : Colors.white38),
              const SizedBox(height: 5),
              Text(titulo, style: TextStyle(color: selecionado ? cor : Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(texto, style: const TextStyle(color: Colors.white54, fontSize: 14)),
  );

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.white38),
    filled: true,
    fillColor: const Color(0xFF1F1F1F),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
  );
}