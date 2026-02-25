import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'package:app_financas/screens/anos_screen.dart';

void main() async {
  // Garante que os widgets do Flutter estejam prontos
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o Firebase com as configurações geradas pelo CLI
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Financeiro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const AnosScreen(),
    );
  }
}

class TesteConexaoPage extends StatelessWidget {
  const TesteConexaoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Teste Firebase")),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            // Tenta ler aquele documento que criamos manualmente
            try {
              var collection = FirebaseFirestore.instance.collection('movimentacoes');
              var querySnapshot = await collection.get();

              if (querySnapshot.docs.isNotEmpty) {
                print("Conectado com sucesso! Encontrei ${querySnapshot.docs.length} documentos.");
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Conectado ao Firebase com sucesso!")),
                );
              } else {
                print("Conectado, mas a coleção está vazia.");
              }
            } catch (e) {
              print("Erro ao conectar: $e");
            }
          },
          child: const Text("Testar Conexão com Firestore"),
        ),
      ),
    );
  }
}