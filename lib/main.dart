import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'state.dart';
import 'theme.dart';
import 'screens/shell.dart';
import 'screens/setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.gumah.noor.audio',
    androidNotificationChannelName: 'تشغيل التلاوات',
    androidNotificationOngoing: true,
  );
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en');
  final state = await AppState.load();
  unawaited(state.loadQuran());
  runApp(AppScope(state: state, child: const NoorApp()));
}

class NoorApp extends StatelessWidget {
  const NoorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return MaterialApp(
      title: 'NOOR | نُور',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: NoorTheme.light(),
      darkTheme: NoorTheme.dark(),
      themeMode: s.themeMode,
      home: s.setupDone ? const Shell() : const SetupScreen(),
    );
  }
}
