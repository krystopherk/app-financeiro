import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class CadastrarGastoVariavelScreen extends StatefulWidget {
  final int ano;
  final String mes;
  final Map<String, dynamic>? dadosEdicao;
  final String? idDocumento;

  const CadastrarGastoVariavelScreen({
    super.key,
    required this.ano,
    required this.mes,
    this.dadosEdicao,
    this.idDocumento,
  });

  @override
  State<CadastrarGastoVariavelScreen> createState() => _CadastrarGastoVariavelScreenState();
}

class _CadastrarGastoVariavelScreenState extends State<CadastrarGastoVariavelScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();

  DateTime _dataSelecionada = DateTime.now();
  String? _categoriaSelecionada;
  String _iconeSelecionado = 'shopping_cart'; // Ícone padrão inicial
  bool _isLoading = false;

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
      _categoriaSelecionada = widget.dadosEdicao!['categoria'];
      _iconeSelecionado = widget.dadosEdicao!['icone_nome'] ?? 'shopping_cart';
      _dataSelecionada = (widget.dadosEdicao!['data'] as Timestamp).toDate();
    } else {
      int mesAlvo = _mesesDoAno.indexOf(widget.mes.toUpperCase()) + 1;
      _dataSelecionada = DateTime(widget.ano, mesAlvo, DateTime.now().day);
    }
  }

  Future<void> _salvarGasto() async {
    if (!_formKey.currentState!.validate() || _categoriaSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Preencha todos os campos!")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      double valorBase = double.parse(_valorController.text.replaceAll(',', '.'));

      final dados = {
        'descricao': _descricaoController.text,
        'valor': valorBase,
        'categoria': _categoriaSelecionada,
        'icone_nome': _iconeSelecionado,
        'tipo_fluxo': 'saida', // Define como saída
        'subtipo': 'variavel', // Define como gasto variável
        'data': Timestamp.fromDate(_dataSelecionada),
        'ano': _dataSelecionada.year,
        'mes_nome': _mesesDoAno[_dataSelecionada.month - 1],
        'pago': true,
      };

      if (widget.idDocumento == null) {
        await FirebaseFirestore.instance.collection('movimentacoes').add(dados);
      } else {
        await FirebaseFirestore.instance.collection('movimentacoes').doc(widget.idDocumento).update(dados);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("Erro ao salvar gasto: $e");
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
          widget.idDocumento == null ? "Novo Gasto Variável" : "Editar Gasto",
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
              _buildLabel("Quanto você gastou?"),
              TextFormField(
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Color(0xFFFBC02D), fontSize: 36, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  hintText: "0,00",
                  hintStyle: TextStyle(color: Colors.white24),
                  prefixText: "R\$ ",
                  prefixStyle: TextStyle(color: Color(0xFFFBC02D), fontSize: 24),
                  border: InputBorder.none,
                ),
                validator: (value) => value!.isEmpty ? "Informe o valor" : null,
              ),
              const Divider(color: Colors.white12),
              const SizedBox(height: 25),

              _buildLabel("O que foi comprado?"),
              TextFormField(
                controller: _descricaoController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration("Ex: Mercado, Farmácia, Pneu..."),
                validator: (value) => value!.isEmpty ? "Informe a descrição" : null,
              ),
              const SizedBox(height: 25),

              _buildLabel("Categoria de Gasto"),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('categorias')
                    .where('tipo', isEqualTo: 'saida')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const LinearProgressIndicator();
                  return DropdownButtonFormField<String>(
                    dropdownColor: const Color(0xFF1F1F1F),
                    value: _categoriaSelecionada,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    hint: const Text("Selecione a categoria", style: TextStyle(color: Colors.white38)),
                    decoration: _inputDecoration(""),
                    items: snapshot.data!.docs.map((doc) {
                      return DropdownMenuItem(value: doc['nome'].toString(), child: Text(doc['nome']));
                    }).toList(),
                    onChanged: (val) {
                      var doc = snapshot.data!.docs.firstWhere((d) => d['nome'] == val);
                      setState(() {
                        _categoriaSelecionada = val;
                        _iconeSelecionado = doc['icone'] ?? 'shopping_cart';
                      });
                    },
                    validator: (val) => val == null ? "Selecione a categoria" : null,
                  );
                },
              ),
              const SizedBox(height: 25),

              _buildLabel("Data do Gasto"),
              InkWell(
                onTap: () async {
                  final int mesAlvo = _mesesDoAno.indexOf(widget.mes.toUpperCase()) + 1;
                  final DateTime? selecionada = await showDatePicker(
                    context: context,
                    initialDate: _dataSelecionada,
                    firstDate: DateTime(widget.ano, mesAlvo, 1),
                    lastDate: DateTime(widget.ano, mesAlvo + 1, 0),
                  );
                  if (selecionada != null) setState(() => _dataSelecionada = selecionada);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
                  decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(15)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat('dd/MM/yyyy').format(_dataSelecionada), style: const TextStyle(color: Colors.white, fontSize: 16)),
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
                  onPressed: _isLoading ? null : _salvarGasto,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFBC02D),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text(
                    "SALVAR GASTO",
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