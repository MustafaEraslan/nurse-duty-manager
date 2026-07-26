import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/head_nurse_providers.dart';
import 'add_nurse_screen.dart';

class NurseListScreen extends ConsumerWidget {
  const NurseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nursesAsync = ref.watch(nursesInWardProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Hemşire Listesi')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Hemşire Ekle'),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AddNurseScreen()),
        ),
      ),
      body: nursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hemşireler yüklenemedi: $e')),
        data: (nurses) {
          if (nurses.isEmpty) {
            return const Center(child: Text('Bölümde kayıtlı hemşire yok'));
          }
          return ListView.separated(
            itemCount: nurses.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final nurse = nurses[index];
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(nurse.fullName),
              );
            },
          );
        },
      ),
    );
  }
}
