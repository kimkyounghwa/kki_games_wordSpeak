import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/game_provider.dart';
import 'screens/language_selection_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WordSpeakGameApp());
}

class WordSpeakGameApp extends StatelessWidget {
  const WordSpeakGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GameProvider(),
      child: MaterialApp(
        title: 'Word Speak Game',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0F3460),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const LanguageSelectionScreen(),
      ),
    );
  }
}
