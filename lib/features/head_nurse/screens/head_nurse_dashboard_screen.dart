import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/login_screen.dart';
import '../../shared/widgets/notification_icon_button.dart';
import '../providers/head_nurse_providers.dart';
import 'create_shift_screen.dart';
import 'head_nurse_chat_contacts_screen.dart';
import 'nurse_list_screen.dart';
import 'shift_calendar_screen.dart';

class HeadNurseDashboardScreen extends ConsumerWidget {
  const HeadNurseDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayShiftsAsync = ref.watch(todayShiftsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Baş Hemşire - Dashboard'),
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
        onRefresh: () async => ref.invalidate(todayShiftsProvider),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Bugünkü Nöbetler', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            todayShiftsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Nöbetler yüklenemedi: $e'),
              data: (shifts) {
                if (shifts.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('Bugün için planlanmış nöbet yok'),
                  );
                }
                return Column(
                  children: shifts
                      .map(
                        (s) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.medical_services_outlined),
                            title: Text(s.nurseName ?? s.nurseId),
                            subtitle: Text(
                              '${s.wardName ?? ''} • ${DateFormat('HH:mm').format(s.startTime)} - ${DateFormat('HH:mm').format(s.endTime)}',
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Nöbet Oluştur'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreateShiftScreen()),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month),
              label: const Text('Nöbet Takvimi'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ShiftCalendarScreen()),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.people_outline),
              label: const Text('Hemşire Listesi'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NurseListScreen()),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Mesajlar'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HeadNurseChatContactsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
