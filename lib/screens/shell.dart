import 'package:flutter/material.dart';
import '../widgets.dart';
import 'home.dart';
import 'quran.dart';
import 'adhkar.dart';
import 'tasbeeh.dart';
import 'more.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: index,
          children: [
            HomeScreen(onNavigate: (i) => setState(() => index = i)),
            const QuranScreen(),
            const AdhkarScreen(),
            const TasbeehScreen(),
            const MoreScreen(),
          ],
        ),
      ),
      bottomNavigationBar:
          FloatingNav(index: index, onTap: (i) => setState(() => index = i)),
    );
  }
}
