import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class CadastrarContaFixaScreen extends StatefulWidget {
  final int ano;
  final String mes;
  final Map<String, dynamic>? dadosEdicao;
  final String? idDocumento;

  const CadastrarContaFixaScreen({
    super.key,
    required this.ano,
    required this.mes,
    this.dadosEdicao,
    this.idDocumento,
  });

  @override
  State<CadastrarContaFixaScreen> createState() => _CadastrarContaFixaScreenState();
}

class _CadastrarContaFixaScreenState extends State<CadastrarContaFixaScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _parcelasController = TextEditingController(text: "1");

  DateTime _dataSelecionada = DateTime.now();
  String? _categoriaSelecionada;
  String _iconeSelecionado = 'receipt_long';
  bool _repetirParcelas = false;
  bool _foiPago = false;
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
      _iconeSelecionado = widget.dadosEdicao!['icone_nome'] ?? 'receipt_long';
      _dataSelecionada = (widget.dadosEdicao!['data'] as Timestamp).toDate();
      _foiPago = widget.dadosEdicao!['pago'] ?? false;
    } else {
      int mesAlvo = _mesesDoAno.indexOf(widget.mes.toUpperCase()) + 1;
      _dataSelecionada = DateTime(widget.ano, mesAlvo, DateTime.now().day);
    }
  }

  Future<void> _salvarContaFixa() async {
    if (!_formKey.currentState!.validate() || _categoriaSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Preencha todos os campos obrigatórios!")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      double valorBase = double.parse(_valorController.text.replaceAll(',', '.'));

      if (widget.idDocumento == null) {
        int numParcelasExtras = _repetirParcelas ? (int.tryParse(_parcelasController.text) ?? 0) : 0;

        for (int i = 0; i <= numParcelasExtras; i++) {
          DateTime dataParcela = DateTime(_dataSelecionada.year, _dataSelecionada.month + i, _dataSelecionada.day);

          await FirebaseFirestore.instance.collection('movimentacoes').add({
            'descricao': _descricaoController.text,
            'valor': valorBase,
            'categoria': _categoriaSelecionada,
            'icone_nome': _iconeSelecionado,
            'tipo_fluxo': 'saida',
            'subtipo': 'fixa',
            'data': Timestamp.fromDate(dataParcela),
            'ano': dataParcela.year,
            'mes_nome': _mesesDoAno[dataParcela.month - 1],
            'pago': _foiPago,
          });
        }
      } else {
        await FirebaseFirestore.instance.collection('movimentacoes').doc(widget.idDocumento).update({
          'descricao': _descricaoController.text,
          'valor': valorBase,
          'categoria': _categoriaSelecionada,
          'icone_nome': _iconeSelecionado,
          'pago': _foiPago,
          'data': Timestamp.fromDate(_dataSelecionada),
          'ano': _dataSelecionada.year,
          'mes_nome': _mesesDoAno[_dataSelecionada.month - 1],
        });
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("Erro ao salvar: $e");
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
          widget.idDocumento == null ? "Nova Conta Fixa" : "Editar Conta Fixa",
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
              _buildLabel("Valor da Conta"),
              TextFormField(
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Color(0xFFE57373), fontSize: 36, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  hintText: "0,00",
                  hintStyle: TextStyle(color: Colors.white24),
                  prefixText: "R\$ ",
                  prefixStyle: TextStyle(color: Color(0xFFE57373), fontSize: 24),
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
                decoration: _inputDecoration("Ex: Aluguel, Internet..."),
                validator: (value) => value!.isEmpty ? "Informe a descrição" : null,
              ),
              const SizedBox(height: 25),

              _buildLabel("Categoria"),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('categorias').where('tipo', isEqualTo: 'saida').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const LinearProgressIndicator();

                  // AQUI: Faltava o 'return' antes do Dropdown
                  return DropdownButtonFormField<String>(
                    dropdownColor: const Color(0xFF1F1F1F),
                    value: _categoriaSelecionada,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    hint: const Text("Selecione a categoria", style: TextStyle(color: Colors.white38)),
                    decoration: _inputDecoration(""),
                    items: snapshot.data!.docs.map((doc) {
                      return DropdownMenuItem(
                          value: doc['nome'].toString(),
                          child: Text(doc['nome'])
                      );
                    }).toList(),
                    onChanged: (val) {
                      var categoriaDoc = snapshot.data!.docs.firstWhere((d) => d['nome'] == val);

                      setState(() {
                        _categoriaSelecionada = val;
                        // Certifique-se que no banco de categorias o campo é 'icone'
                        _iconeSelecionado = categoriaDoc['icone'] ?? 'receipt_long';
                      });

                      debugPrint("Categoria: $val | Ícone capturado: $_iconeSelecionado");
                    },
                    validator: (val) => val == null ? "Selecione a categoria" : null,
                  );
                },
              ),
              const SizedBox(height: 25),

              _buildLabel("Status de Pagamento"),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(15)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(_foiPago ? Icons.check_circle : Icons.error_outline, color: _foiPago ? Colors.greenAccent : Colors.orangeAccent),
                        const SizedBox(width: 10),
                        const Text("Esta conta já foi paga?", style: TextStyle(color: Colors.white)),
                      ],
                    ),
                    Switch(
                      value: _foiPago,
                      activeColor: Colors.greenAccent,
                      onChanged: (val) => setState(() => _foiPago = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),

              _buildLabel("Vencimento"),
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
                  padding: const EdgeInsets.all(18),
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
              const SizedBox(height: 25),

              if (widget.idDocumento == null)
                _buildRepetirSwitch(),

              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _salvarContaFixa,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE57373),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : Text(
                      widget.idDocumento == null ? "SALVAR CONTA" : "SALVAR ALTERAÇÕES",
                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRepetirSwitch() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(15)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.repeat, color: Colors.white38, size: 20),
                  SizedBox(width: 10),
                  Text("Repetir nos próximos meses?", style: TextStyle(color: Colors.white)),
                ],
              ),
              Switch(
                value: _repetirParcelas,
                activeColor: Colors.blueAccent,
                onChanged: (val) => setState(() => _repetirParcelas = val),
              ),
            ],
          ),
          if (_repetirParcelas) ...[
            const Divider(color: Colors.white10),
            TextFormField(
              controller: _parcelasController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration("Quantidade de meses").copyWith(
                prefixIcon: const Icon(Icons.plus_one, color: Colors.white38),
              ),
            ),
          ]
        ],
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