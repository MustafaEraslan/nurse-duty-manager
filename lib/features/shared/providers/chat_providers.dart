import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/chat_message.dart';
import '../../../models/profile.dart';
import '../../../services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';

/// All chat messages involving the current user (RLS already restricts rows
/// to ones where I'm the sender or receiver), used to derive each 1:1 thread.
final myMessagesStreamProvider = StreamProvider<List<ChatMessage>>((ref) {
  return SupabaseService.client
      .from('chat_messages')
      .stream(primaryKey: ['id'])
      .order('created_at')
      .map((rows) => rows.map(ChatMessage.fromJson).toList());
});

/// Messages exchanged with [otherUserId] specifically.
final conversationProvider =
    Provider.family<AsyncValue<List<ChatMessage>>, String>((ref, otherUserId) {
  final all = ref.watch(myMessagesStreamProvider);
  return all.whenData(
    (messages) => messages
        .where((m) => m.senderId == otherUserId || m.receiverId == otherUserId)
        .toList(),
  );
});

/// Who the current nurse is allowed to message today: the head nurse of
/// their ward (always, for escalation) plus any nurse sharing a shift with
/// them today.
final dutyContactsProvider = FutureProvider<List<Profile>>((ref) async {
  final me = await ref.watch(currentProfileProvider.future);
  if (me?.wardId == null) return [];

  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day).toUtc();
  final endOfDay = startOfDay.add(const Duration(days: 1));

  final headNurseData = await SupabaseService.client
      .from('profiles')
      .select()
      .eq('ward_id', me!.wardId!)
      .eq('role', 'head_nurse')
      .maybeSingle();

  final myShifts = await SupabaseService.client
      .from('shifts')
      .select('id')
      .eq('nurse_id', me.id)
      .lt('start_time', endOfDay.toIso8601String())
      .gte('end_time', startOfDay.toIso8601String());

  final contacts = <String, Profile>{};

  if (headNurseData != null) {
    final headNurse = Profile.fromJson(headNurseData);
    contacts[headNurse.id] = headNurse;
  }

  if ((myShifts as List).isNotEmpty) {
    final partnersData = await SupabaseService.client
        .from('shifts')
        .select('profiles!nurse_id(id, full_name, role, ward_id)')
        .eq('ward_id', me.wardId!)
        .neq('nurse_id', me.id)
        .lt('start_time', endOfDay.toIso8601String())
        .gte('end_time', startOfDay.toIso8601String());

    for (final row in (partnersData as List)) {
      final profileJson = (row as Map<String, dynamic>)['profiles'] as Map<String, dynamic>?;
      if (profileJson == null) continue;
      final partner = Profile.fromJson(profileJson);
      contacts[partner.id] = partner;
    }
  }

  return contacts.values.toList();
});

class ChatController {
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String wardId,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;

    await SupabaseService.client.from('chat_messages').insert({
      'sender_id': senderId,
      'receiver_id': receiverId,
      'ward_id': wardId,
      'body': trimmed,
    });
  }
}

final chatControllerProvider = Provider((ref) => ChatController());
