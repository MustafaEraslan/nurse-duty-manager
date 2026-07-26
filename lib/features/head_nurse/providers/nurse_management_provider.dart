import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/supabase_service.dart';

class NurseManagementController {
  Future<void> createNurse({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await SupabaseService.client.functions.invoke(
      'create-nurse',
      body: {
        'fullName': fullName,
        'email': email,
        'password': password,
      },
    );

    if (response.status != 200) {
      final error = (response.data is Map) ? response.data['error'] : null;
      throw Exception(error ?? 'Hemşire oluşturulamadı');
    }
  }
}

final nurseManagementControllerProvider = Provider((ref) => NurseManagementController());
