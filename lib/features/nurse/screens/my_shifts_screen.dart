import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/shift.dart';
import '../../../services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';

final myShiftsProvider = FutureProvider<List<Shift>>((ref) async {
  final me = await ref.watch(currentProfileProvider.future);
  if (me == null) return [];

  final data = await SupabaseService.client
      .from('shifts')
      .select('*, wards(name)')
      .eq('nurse_id', me.id)
      .order('start_time');

  return (data as List).map((e) => Shift.fromJson(e as Map<String, dynamic>)).toList();
});

class MyShiftsScreen extends ConsumerWidget {
  const MyShiftsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shiftsAsync = ref.watch(myShiftsProvider);
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(title: const Text('Nöbet Takvimim')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myShiftsProvider),
        child: shiftsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Nöbetler yüklenemedi: $e')),
          data: (shifts) {
            if (shifts.isEmpty) {
              return ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: Text('Planlanmış nöbet yok')),
                  ),
                ],
              );
            }
            return ListView.separated(
              itemCount: shifts.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final s = shifts[index];
                return ListTile(
                  leading: const Icon(Icons.medical_services_outlined),
                  title: Text(s.wardName ?? ''),
                  subtitle: Text(
                    '${dateFormat.format(s.startTime)} - ${dateFormat.format(s.endTime)}',
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
