import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../models/shift.dart';
import '../providers/head_nurse_providers.dart';

class ShiftCalendarScreen extends ConsumerStatefulWidget {
  const ShiftCalendarScreen({super.key});

  @override
  ConsumerState<ShiftCalendarScreen> createState() => _ShiftCalendarScreenState();
}

class _ShiftCalendarScreenState extends ConsumerState<ShiftCalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
  }

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final shiftsAsync = ref.watch(allShiftsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Nöbet Takvimi')),
      body: shiftsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Nöbetler yüklenemedi: $e')),
        data: (shifts) {
          final byDay = <DateTime, List<Shift>>{};
          for (final s in shifts) {
            var day = _dayKey(s.startTime);
            final lastDay = _dayKey(s.endTime);
            while (!day.isAfter(lastDay)) {
              byDay.putIfAbsent(day, () => []).add(s);
              day = day.add(const Duration(days: 1));
            }
          }

          final selectedShifts = byDay[_dayKey(_selectedDay ?? _focusedDay)] ?? [];

          return Column(
            children: [
              TableCalendar<Shift>(
                firstDay: DateTime.now().subtract(const Duration(days: 365)),
                lastDay: DateTime.now().add(const Duration(days: 365)),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                eventLoader: (day) => byDay[_dayKey(day)] ?? [],
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                  });
                },
                onPageChanged: (focused) => _focusedDay = focused,
              ),
              const Divider(height: 1),
              Expanded(
                child: selectedShifts.isEmpty
                    ? const Center(child: Text('Bu tarihte nöbet yok'))
                    : ListView.builder(
                        itemCount: selectedShifts.length,
                        itemBuilder: (context, index) {
                          final shift = selectedShifts[index];
                          final spansMultipleDays =
                              _dayKey(shift.startTime) != _dayKey(shift.endTime);
                          final timeFormat = spansMultipleDays
                              ? DateFormat('dd.MM HH:mm')
                              : DateFormat('HH:mm');
                          return ListTile(
                            leading: const Icon(Icons.medical_services_outlined),
                            title: Text(shift.nurseName ?? shift.nurseId),
                            subtitle: Text(
                              '${shift.wardName ?? ''}\n${timeFormat.format(shift.startTime)} - ${timeFormat.format(shift.endTime)}',
                            ),
                            isThreeLine: true,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
