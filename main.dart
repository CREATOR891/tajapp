import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'i18n.dart';
import 'screens.dart';

// The publishable (anon) key is meant to be used in client apps. Access is
// protected by Row Level Security policies in the database.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL',
    defaultValue: 'https://bbjdgpxatwnltnzeyhmi.supabase.co');
const supabaseKey = String.fromEnvironment('SUPABASE_KEY',
    defaultValue: 'sb_publishable_rtYD3t4gFzEf3-OdVvl_sQ_2zzNoLrG');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: T.lang,
      builder: (_, lang, __) => MaterialApp(
        title: 'SuperApp TJ',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF1F3A7A),
          useMaterial3: true,
        ),
        home: AuthGate(key: ValueKey(lang)),
      ),
    );
  }
}
