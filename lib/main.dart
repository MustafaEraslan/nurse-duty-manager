import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'services/supabase_service.dart';
import 'features/shared/screens/role_router_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await SupabaseService.init(
    url: dotenv.env[AppConstants.supabaseUrlEnvKey]!,
    anonKey: dotenv.env[AppConstants.supabaseAnonKeyEnvKey]!,
  );

  runApp(const ProviderScope(child: NurseDutyManagerApp()));
}

class NurseDutyManagerApp extends StatelessWidget {
  const NurseDutyManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nöbet Yönetimi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2E7D8F),
        useMaterial3: true,
      ),
      home: const RoleRouterScreen(),
    );
  }
}
