import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../models/profile.dart';
import '../../../models/shift.dart';
import '../../../services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';

/// The current nurse's shift for today, if any.
final myTodayShiftProvider = FutureProvider<Shift?>((ref) async {
  final me = await ref.watch(currentProfileProvider.future);
  if (me == null) return null;

  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day).toUtc();
  final endOfDay = startOfDay.add(const Duration(days: 1));

  final data = await SupabaseService.client
      .from('shifts')
      .select('*, wards(name)')
      .eq('nurse_id', me.id)
      .lt('start_time', endOfDay.toIso8601String())
      .gte('end_time', startOfDay.toIso8601String())
      .order('start_time')
      .limit(1)
      .maybeSingle();

  if (data == null) return null;
  return Shift.fromJson(data);
});

/// Other nurses sharing the current user's ward, for targeted quick alerts.
final wardColleaguesProvider = FutureProvider<List<Profile>>((ref) async {
  final me = await ref.watch(currentProfileProvider.future);
  if (me?.wardId == null) return [];

  final data = await SupabaseService.client
      .from('profiles')
      .select()
      .eq('ward_id', me!.wardId!)
      .neq('id', me.id)
      .order('full_name');

  return (data as List).map((e) => Profile.fromJson(e as Map<String, dynamic>)).toList();
});

class QuickAlertController {
  Future<void> send({
    required String senderId,
    required String wardId,
    required AlertType alertType,
    String? receiverId,
  }) async {
    await SupabaseService.client.from('quick_alerts').insert({
      'sender_id': senderId,
      'ward_id': wardId,
      'alert_type': alertType.value,
      'receiver_id': receiverId,
    });
  }
}

final quickAlertControllerProvider = Provider((ref) => QuickAlertController());
