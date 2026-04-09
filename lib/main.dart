import 'package:flutter/material.dart';
import 'package:gissurvey/providers/survey_provider.dart';
import 'package:gissurvey/ui/splash_screen.dart';
import 'package:provider/provider.dart';

// lib/main.dart
void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SurveyProvider()..fetchPoints()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Techno GIS Survey',
      theme: ThemeData(primarySwatch: Colors.indigo),
      // SET HALAMAN PERTAMA KE SPLASH SCREEN
      home: SplashScreen(), 
    );
  }
}