import 'package:flutter/material.dart';

class AppIcons {
  // Mapa centralizado de ícones do projeto
  static const Map<String, IconData> todos = {
    // TRABALHO E ENTRADAS
    'attach_money': Icons.attach_money,
    'monetization_on': Icons.monetization_on,
    'work': Icons.work,
    'trending_up': Icons.trending_up,
    'payments': Icons.payments,
    'account_balance': Icons.account_balance,
    'stars': Icons.stars,
    'category': Icons.category,

    // MORADIA E CONTAS FIXAS
    'home': Icons.home,
    'house': Icons.house,
    'electric_bolt': Icons.electric_bolt, // Luz
    'water_drop': Icons.water_drop,       // Água
    'language': Icons.language,           // Internet
    'phone_android': Icons.phone_android, // Celular
    'receipt_long': Icons.receipt_long,   // Boletos em geral
    'school': Icons.school,               // Educação

    // GASTOS VARIÁVEIS / ESTILO DE VIDA
    'shopping_cart': Icons.shopping_cart, // Mercado
    'shopping_bag': Icons.shopping_bag,   // Compras/Roupas
    'restaurant': Icons.restaurant,       // Comida/iFood
    'local_bar': Icons.local_bar,         // Lazer
    'directions_car': Icons.directions_car, // Combustível/Uber
    'medical_services': Icons.medical_services, // Farmácia/Saúde
    'fitness_center': Icons.fitness_center, // Academia
    'pets': Icons.pets,                   // Pet Shop

    // CARTÕES E BANCO
    'credit_card': Icons.credit_card,
    'account_balance_wallet': Icons.account_balance_wallet,
    'savings': Icons.savings,
    'redeem': Icons.redeem,               // Presentes/Bônus

    // OUTROS
    'more_horiz': Icons.more_horiz,
    'help_outline': Icons.help_outline,
  };

  // Função utilitária para buscar o ícone com segurança (fallback)
  static IconData getIcon(String? nome) {
    return todos[nome] ?? Icons.help_outline;
  }
}