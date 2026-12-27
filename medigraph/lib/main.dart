import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:win32_registry/win32_registry.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'core/language.dart';
import 'core/config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows) _registerWindowsAuthProtocol();
  if (AppConfig.supabaseEnabled) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }
  runApp(const ProviderScope(child: MediGraphApp()));
}

void _registerWindowsAuthProtocol() {
  const scheme = 'medigraph';
  final protocol = CURRENT_USER.create('Software\\Classes\\$scheme');
  protocol.setValue('URL Protocol', const RegistryValue.string(''));
  final command = protocol.create('shell\\open\\command');
  command.setValue(
    '',
    RegistryValue.string('"${Platform.resolvedExecutable}" "%1"'),
  );
  command.close();
  protocol.close();
}

class MediGraphApp extends ConsumerWidget {
  const MediGraphApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'MediGraph',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: ref.watch(languageProvider),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: ref.watch(routerProvider),
    );
  }
}
