import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../../models/profile.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/nurse_providers.dart';

class QuickAlertScreen extends ConsumerStatefulWidget {
  const QuickAlertScreen({super.key});

  @override
  ConsumerState<QuickAlertScreen> createState() => _QuickAlertScreenState();
}

class _QuickAlertScreenState extends ConsumerState<QuickAlertScreen> {
  Profile? _selectedReceiver; // null = whole ward
  bool _isSending = false;

  static const _alertColors = <AlertType, Color>{
    AlertType.patientArrived: Color(0xFFD32F2F),
    AlertType.goingToSleep: Color(0xFF5C6BC0),
    AlertType.canSleep: Color(0xFF43A047),
    AlertType.breakTime: Color(0xFF8D6E63),
    AlertType.needHelp: Color(0xFFE64A19),
    AlertType.allClear: Color(0xFF00897B),
  };

  Future<void> _sendAlert(AlertType type) async {
    setState(() => _isSending = true);
    try {
      final me = await ref.read(currentProfileProvider.future);
      if (me?.wardId == null) return;

      await ref.read(quickAlertControllerProvider).send(
            senderId: me!.id,
            wardId: me.wardId!,
            alertType: type,
            receiverId: _selectedReceiver?.id,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${type.label} gönderildi')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gönderilemedi: ${Validators.friendlyError(e)}')),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colleaguesAsync = ref.watch(wardColleaguesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Hızlı Bildirim')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: colleaguesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Kişiler yüklenemedi: $e'),
              data: (colleagues) => DropdownButtonFormField<Profile?>(
                initialValue: _selectedReceiver,
                decoration: const InputDecoration(
                  labelText: 'Alıcı',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<Profile?>(
                    value: null,
                    child: Text('Tüm Bölüme Gönder'),
                  ),
                  ...colleagues.map(
                    (c) => DropdownMenuItem<Profile?>(value: c, child: Text(c.fullName)),
                  ),
                ],
                onChanged: (value) => setState(() => _selectedReceiver = value),
              ),
            ),
          ),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: AlertType.values.map((type) {
                return _AlertButton(
                  type: type,
                  color: _alertColors[type]!,
                  enabled: !_isSending,
                  onPressed: () => _sendAlert(type),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertButton extends StatelessWidget {
  final AlertType type;
  final Color color;
  final bool enabled;
  final VoidCallback onPressed;

  const _AlertButton({
    required this.type,
    required this.color,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? onPressed : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Center(
            child: Text(
              type.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
