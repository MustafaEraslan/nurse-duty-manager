import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/login_screen.dart';
import '../../shared/screens/notification_history_screen.dart';
import '../../shared/widgets/notification_icon_button.dart';
import '../providers/nurse_providers.dart';
import 'chat_contacts_screen.dart';
import 'my_shifts_screen.dart';
import 'quick_alert_screen.dart';

class NurseHomeScreen extends ConsumerWidget {
  const NurseHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayShiftAsync = ref.watch(myTodayShiftProvider);
    final dateFormat = DateFormat('HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ana Ekran'),
        actions: [
          const NotificationIconButton(),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(authControllerProvider).signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myTodayShiftProvider),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Bugünkü Nöbetim', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            todayShiftAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Nöbet yüklenemedi: $e'),
              data: (shift) {
                if (shift == null) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Bugün için planlanmış nöbetiniz yok'),
                    ),
                  );
                }
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.medical_services_outlined),
                    title: Text(shift.wardName ?? ''),
                    subtitle: Text(
                      '${dateFormat.format(shift.startTime)} - ${dateFormat.format(shift.endTime)}',
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.campaign_outlined),
              label: const Text('Hızlı Bildirim Gönder'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QuickAlertScreen()),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Mesajlar'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChatContactsScreen()),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month),
              label: const Text('Nöbet Takvimim'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyShiftsScreen()),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.history),
              label: const Text('Bildirim Geçmişi'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationHistoryScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
