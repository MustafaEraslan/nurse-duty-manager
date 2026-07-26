import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../shared/providers/chat_providers.dart';
import '../../shared/screens/chat_conversation_screen.dart';

/// Who a nurse can message: the head nurse of their ward (always, for
/// escalation) and any nurse they share a shift with today.
class ChatContactsScreen extends ConsumerWidget {
  const ChatContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsAsync = ref.watch(dutyContactsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mesajlar')),
      body: contactsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(Validators.friendlyError(e))),
        data: (contacts) {
          if (contacts.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Bugün için nöbet arkadaşınız yok ve baş hemşire bulunamadı',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: contacts.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final contact = contacts[index];
              final isHeadNurse = contact.role == UserRole.headNurse;
              return ListTile(
                leading: CircleAvatar(
                  child: Icon(isHeadNurse ? Icons.shield_outlined : Icons.person),
                ),
                title: Text(contact.fullName),
                subtitle: Text(isHeadNurse ? 'Baş Hemşire' : 'Günün Nöbetçi Hemşiresi'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChatConversationScreen(
                      otherUserId: contact.id,
                      otherUserName: contact.fullName,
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
