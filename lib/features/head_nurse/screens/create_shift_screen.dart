import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/validators.dart';
import '../../../models/profile.dart';
import '../../../models/ward.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/head_nurse_providers.dart';

class CreateShiftScreen extends ConsumerStatefulWidget {
  const CreateShiftScreen({super.key});

  @override
  ConsumerState<CreateShiftScreen> createState() => _CreateShiftScreenState();
}

class _CreateShiftScreenState extends ConsumerState<CreateShiftScreen> {
  Profile? _selectedNurse;
  Ward? _selectedWard;
  DateTime? _startTime;
  DateTime? _endTime;
  bool _isSaving = false;
  String? _errorMessage;

  final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = (isStart ? _startTime : _endTime) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;

    final combined = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isStart) {
        _startTime = combined;
      } else {
        _endTime = combined;
      }
    });
  }

  Future<void> _handleCreate() async {
    if (_selectedNurse == null || _selectedWard == null || _startTime == null || _endTime == null) {
      setState(() => _errorMessage = 'Lütfen tüm alanları doldurun');
      return;
    }
    if (!_endTime!.isAfter(_startTime!)) {
      setState(() => _errorMessage = 'Bitiş saati başlangıçtan sonra olmalı');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final headNurse = await ref.read(currentProfileProvider.future);
      await ref.read(shiftControllerProvider).createShift(
            nurseId: _selectedNurse!.id,
            wardId: _selectedWard!.id,
            startTime: _startTime!,
            endTime: _endTime!,
            createdBy: headNurse!.id,
          );

      ref.invalidate(todayShiftsProvider);
      ref.invalidate(allShiftsProvider);

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nöbet oluşturuldu')),
      );
    } catch (e) {
      setState(() => _errorMessage = Validators.friendlyError(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nursesAsync = ref.watch(nursesInWardProvider);
    final wardsAsync = ref.watch(wardsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Nöbet Oluştur')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            nursesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Hemşireler yüklenemedi: $e'),
              data: (nurses) => DropdownButtonFormField<Profile>(
                initialValue: _selectedNurse,
                decoration: const InputDecoration(
                  labelText: 'Hemşire Seç',
                  border: OutlineInputBorder(),
                ),
                items: nurses
                    .map((n) => DropdownMenuItem(value: n, child: Text(n.fullName)))
                    .toList(),
                onChanged: (value) => setState(() => _selectedNurse = value),
              ),
            ),
            const SizedBox(height: 16),
            wardsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Bölümler yüklenemedi: $e'),
              data: (wards) => DropdownButtonFormField<Ward>(
                initialValue: _selectedWard,
                decoration: const InputDecoration(
                  labelText: 'Bölüm Seç',
                  border: OutlineInputBorder(),
                ),
                items: wards
                    .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
                    .toList(),
                onChanged: (value) => setState(() => _selectedWard = value),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Başlangıç'),
              subtitle: Text(_startTime == null ? 'Seçilmedi' : _dateFormat.format(_startTime!)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () => _pickDateTime(isStart: true),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bitiş'),
              subtitle: Text(_endTime == null ? 'Seçilmedi' : _dateFormat.format(_endTime!)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () => _pickDateTime(isStart: false),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving ? null : _handleCreate,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Nöbeti Oluştur'),
            ),
          ],
        ),
      ),
    );
  }
}
