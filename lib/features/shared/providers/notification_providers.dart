import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/app_notification.dart';
import '../../../services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';

final unreadNotificationCountProvider = FutureProvider<int>((ref) async {
  final notifications = await ref.watch(notificationsProvider.future);
  return notifications.where((n) => !n.isRead).length;
});

final notificationsProvider = FutureProvider<List<AppNotification>>((ref) async {
  final me = await ref.watch(currentProfileProvider.future);
  if (me == null) return [];

  final data = await SupabaseService.client
      .from('notifications')
      .select('*, profiles!sender_id(full_name)')
      .eq('receiver_id', me.id)
      .order('created_at', ascending: false);

  return (data as List)
      .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
      .toList();
});

class NotificationController {
  Future<void> markAsRead(String id) async {
    await SupabaseService.client.from('notifications').update({'is_read': true}).eq('id', id);
  }
}

final notificationControllerProvider = Provider((ref) => NotificationController());
