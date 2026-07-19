import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/login_screen.dart';
import '../../head_nurse/screens/head_nurse_dashboard_screen.dart';
import '../../nurse/screens/nurse_home_screen.dart';

/// Decides which dashboard to show based on the logged-in user's role.
class RoleRouterScreen extends ConsumerWidget {
  const RoleRouterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);

    return profileAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        body: Center(child: Text('Bir hata oluştu: $error')),
      ),
      data: (profile) {
        if (profile == null) {
          return const LoginScreen();
        }
        switch (profile.role) {
          case UserRole.headNurse:
            return const HeadNurseDashboardScreen();
          case UserRole.nurse:
            return const NurseHomeScreen();
        }
      },
    );
  }
}
