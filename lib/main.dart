import 'package:flutter/material.dart';

import 'app.dart';
import 'theme.dart';

void main() {
  runApp(const ViseTubeApp());
}

class ViseTubeApp extends StatelessWidget {
  const ViseTubeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ViseTube',
      debugShowCheckedModeBanner: false,
      theme: ViseTubeTheme.dark,
      home: const MainScaffold(),
    );
  }
}
