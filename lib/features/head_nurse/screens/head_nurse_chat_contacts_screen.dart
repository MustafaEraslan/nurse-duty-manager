import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/validators.dart';
import '../../shared/screens/chat_conversation_screen.dart';
import '../providers/head_nurse_providers.dart';

/// Who the head nurse can message: every nurse in their ward.
class HeadNurseChatContactsScreen extends ConsumerWidget {
  const HeadNurseChatContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nursesAsync = ref.watch(nursesInWardProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mesajlar')),
      body: nursesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(Validators.friendlyError(e))),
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
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChatConversationScreen(
                      otherUserId: nurse.id,
                      otherUserName: nurse.fullName,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
