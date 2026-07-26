import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/profile.dart';
import '../../../models/shift.dart';
import '../../../models/ward.dart';
import '../../../services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';

final wardsProvider = FutureProvider<List<Ward>>((ref) async {
  final data = await SupabaseService.client.from('wards').select().order('name');
  return (data as List).map((e) => Ward.fromJson(e as Map<String, dynamic>)).toList();
});

/// Nurses in the current head nurse's ward.
final nursesInWardProvider = FutureProvider<List<Profile>>((ref) async {
  final headNurse = await ref.watch(currentProfileProvider.future);
  if (headNurse?.wardId == null) return [];

  final data = await SupabaseService.client
      .from('profiles')
      .select()
      .eq('ward_id', headNurse!.wardId!)
      .eq('role', 'nurse')
      .order('full_name');

  return (data as List).map((e) => Profile.fromJson(e as Map<String, dynamic>)).toList();
});

/// Today's shifts across the head nurse's ward.
final todayShiftsProvider = FutureProvider<List<Shift>>((ref) async {
  final headNurse = await ref.watch(currentProfileProvider.future);
  if (headNurse?.wardId == null) return [];

  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day).toUtc();
  final endOfDay = startOfDay.add(const Duration(days: 1));

  final data = await SupabaseService.client
      .from('shifts')
      .select('*, profiles!nurse_id(full_name), wards(name)')
      .eq('ward_id', headNurse!.wardId!)
      .lt('start_time', endOfDay.toIso8601String())
      .gte('end_time', startOfDay.toIso8601String())
      .order('start_time');

  return (data as List).map((e) => Shift.fromJson(e as Map<String, dynamic>)).toList();
});

/// All upcoming/past shifts for the calendar view.
final allShiftsProvider = FutureProvider<List<Shift>>((ref) async {
  final headNurse = await ref.watch(currentProfileProvider.future);
  if (headNurse?.wardId == null) return [];

  final data = await SupabaseService.client
      .from('shifts')
      .select('*, profiles!nurse_id(full_name), wards(name)')
      .eq('ward_id', headNurse!.wardId!)
      .order('start_time');

  return (data as List).map((e) => Shift.fromJson(e as Map<String, dynamic>)).toList();
});

class ShiftController {
  Future<void> createShift({
    required String nurseId,
    required String wardId,
    required DateTime startTime,
    required DateTime endTime,
    required String createdBy,
  }) async {
    await SupabaseService.client.from('shifts').insert({
      'nurse_id': nurseId,
      'ward_id': wardId,
      'start_time': startTime.toUtc().toIso8601String(),
      'end_time': endTime.toUtc().toIso8601String(),
      'created_by': createdBy,
    });
  }
}

final shiftControllerProvider = Provider((ref) => ShiftController());
