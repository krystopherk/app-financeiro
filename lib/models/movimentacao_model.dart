import 'package:cloud_firestore/cloud_firestore.dart';

class Movimentacao {
  String id;
  String descricao;
  double valor;
  String tipoFluxo; // 'entrada', 'fixa', 'variavel', 'investimento'
  String categoria;
  DateTime data;
  int ano;
  int mes;
  bool pago;

  Movimentacao({
    required this.id,
    required this.descricao,
    required this.valor,
    required this.tipoFluxo,
    required this.categoria,
    required this.data,
    required this.ano,
    required this.mes,
    this.pago = false,
  });

  // Converte o documento do Firebase para o nosso objeto Dart
  factory Movimentacao.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return Movimentacao(
      id: doc.id,
      descricao: data['descricao'] ?? '',
      valor: (data['valor'] ?? 0).toDouble(),
      tipoFluxo: data['tipo_fluxo'] ?? '',
      categoria: data['categoria'] ?? '',
      data: (data['data'] as Timestamp).toDate(),
      ano: data['ano'] ?? 0,
      mes: data['mes'] ?? 0,
      pago: data['pago'] ?? false,
    );
  }
}