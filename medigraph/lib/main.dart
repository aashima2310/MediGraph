import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/auth_protocol_stub.dart'
    if (dart.library.io) 'core/auth_protocol_io.dart'
    as auth_protocol;
import 'core/url_strategy_stub.dart'
    if (dart.library.html) 'core/url_strategy_web.dart'
    as web_url_strategy;
import 'core/router.dart';
import 'core/theme.dart';
import 'core/language.dart';
import 'core/config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  auth_protocol.registerWindowsAuthProtocol();
  web_url_strategy.configureWebUrlStrategy();
  if (AppConfig.supabaseEnabled) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }
  runApp(const ProviderScope(child: MediGraphApp()));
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
