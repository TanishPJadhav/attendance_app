import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/timetable_slot.dart';
import '../models/semester.dart';
import '../services/notification_service.dart';

class TimetableScreen extends StatefulWidget {
  final Semester semester;
  const TimetableScreen({super.key, required this.semester});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final _subjectCtrl = TextEditingController();
  final _startCtrl = TextEditingController(text: '09:00');
  final _endCtrl = TextEditingController(text: '10:00');
  final Set<String> _selectedDays = {};
  List<TimetableSlot> _slots = [];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  @override
  void didUpdateWidget(TimetableScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.semester.id != widget.semester.id) _loadSlots();
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSlots() async {
    final slots = await DatabaseHelper.instance
        .getAllSlots(widget.semester.id!);
    setState(() => _slots = slots);
  }

  bool _isValidTime(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return false;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    return h != null && m != null &&
        h >= 0 && h < 24 && m >= 0 && m < 60;
  }

  Future<void> _addSlot() async {
    final subject = _subjectCtrl.text.trim();
    if (subject.isEmpty) {
      _showSnack('❌ Enter a subject name', Colors.red);
      return;
    }
    if (_selectedDays.isEmpty) {
      _showSnack('❌ Select at least one day', Colors.red);
      return;
    }
    if (!_isValidTime(_startCtrl.text) ||
        !_isValidTime(_endCtrl.text)) {
      _showSnack('❌ Enter valid times in HH:MM format', Colors.red);
      return;
    }
    try {
      for (final day in _selectedDays) {
        await DatabaseHelper.instance.insertSlot(TimetableSlot(
          semesterId: widget.semester.id,
          subject: subject,
          day: day,
          startTime: _startCtrl.text,
          endTime: _endCtrl.text,
          isTemp: false,
        ));
      }
      _subjectCtrl.clear();
      setState(() => _selectedDays.clear());
      await _loadSlots();
      await _rescheduleNotifications();
      _showSnack('✅ Classes added!', Colors.green);
    } catch (e) {
      _showSnack('❌ Error: $e', Colors.red);
    }
  }

  Future<void> _deleteSlot(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Class'),
        content: const Text(
            'Are you sure you want to delete this class?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.deleteSlot(id);
      await _loadSlots();
      await _rescheduleNotifications();
      _showSnack('🗑 Class deleted', Colors.red);
    }
  }

  void _showRevertDialog(TimetableSlot slot) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revert Temporary Change'),
        content: Text(
            'Remove the temporary change for ${slot.subject} on ${slot.day} and mark it permanent again?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await DatabaseHelper.instance
                  .updateSlot(TimetableSlot(
                id: slot.id,
                semesterId: slot.semesterId,
                subject: slot.subject,
                day: slot.day,
                startTime: slot.startTime,
                endTime: slot.endTime,
                isTemp: false,
              ));
              await _loadSlots();
              await _rescheduleNotifications();
              if (ctx.mounted) Navigator.pop(ctx);
              _showSnack('✅ Reverted to permanent!', Colors.green);
            },
            child: const Text('Revert',
                style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
  }

  void _showEditSheet(TimetableSlot slot) {
    final editSubjectCtrl =
        TextEditingController(text: slot.subject);
    final editStartCtrl =
        TextEditingController(text: slot.startTime);
    final editEndCtrl = TextEditingController(text: slot.endTime);
    String editDay = slot.day;
    bool isTemporary = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20, right: 20, top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Edit Class',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('Change subject, day or time.',
                        style: TextStyle(
                            color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 16),

                    // Toggle
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF0FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text('Change Type:',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14)),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setSheetState(
                                    () => isTemporary = false),
                                child: Container(
                                  padding: const EdgeInsets
                                      .symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: !isTemporary
                                        ? const Color(0xFF6C63FF)
                                        : Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(8),
                                    border: Border.all(
                                        color: const Color(
                                            0xFF6C63FF)),
                                  ),
                                  alignment: Alignment.center,
                                  child: Column(children: [
                                    Icon(Icons.repeat,
                                        color: !isTemporary
                                            ? Colors.white
                                            : const Color(
                                                0xFF6C63FF),
                                        size: 20),
                                    const SizedBox(height: 4),
                                    Text('Permanent',
                                        style: TextStyle(
                                            color: !isTemporary
                                                ? Colors.white
                                                : const Color(
                                                    0xFF6C63FF),
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 13)),
                                    Text('Every week',
                                        style: TextStyle(
                                            color: !isTemporary
                                                ? Colors.white
                                                    .withValues(
                                                        alpha: 0.8)
                                                : Colors.grey,
                                            fontSize: 11)),
                                  ]),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setSheetState(
                                    () => isTemporary = true),
                                child: Container(
                                  padding: const EdgeInsets
                                      .symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isTemporary
                                        ? Colors.orange
                                        : Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(8),
                                    border: Border.all(
                                        color: Colors.orange),
                                  ),
                                  alignment: Alignment.center,
                                  child: Column(children: [
                                    Icon(Icons.today,
                                        color: isTemporary
                                            ? Colors.white
                                            : Colors.orange,
                                        size: 20),
                                    const SizedBox(height: 4),
                                    Text('Temporary',
                                        style: TextStyle(
                                            color: isTemporary
                                                ? Colors.white
                                                : Colors.orange,
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 13)),
                                    Text('This week only',
                                        style: TextStyle(
                                            color: isTemporary
                                                ? Colors.white
                                                    .withValues(
                                                        alpha: 0.8)
                                                : Colors.grey,
                                            fontSize: 11)),
                                  ]),
                                ),
                              ),
                            ),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: editSubjectCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Subject Name',
                        prefixIcon:
                            const Icon(Icons.book_outlined),
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (!isTemporary) ...[
                      const Text('Select Day:',
                          style: TextStyle(
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: _days.map((d) {
                          final sel = editDay == d;
                          return ChoiceChip(
                            label: Text(d),
                            selected: sel,
                            onSelected: (_) => setSheetState(
                                () => editDay = d),
                            selectedColor:
                                const Color(0xFF6C63FF),
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                                color: sel
                                    ? Colors.white
                                    : Colors.black),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Colors.orange.shade200),
                        ),
                        child: Row(children: [
                          const Icon(Icons.info_outline,
                              color: Colors.orange, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Only this week\'s "${slot.day}" class will change.',
                              style: TextStyle(
                                  color: Colors.orange.shade800,
                                  fontSize: 12),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 12),
                    ],

                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: editStartCtrl,
                          readOnly: true,
                          onTap: () async {
                            final p =
                                editStartCtrl.text.split(':');
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                  hour: int.tryParse(p[0]) ?? 9,
                                  minute:
                                      int.tryParse(p[1]) ?? 0),
                            );
                            if (picked != null) {
                              editStartCtrl.text =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            }
                          },
                          decoration: InputDecoration(
                            labelText: 'Start Time',
                            prefixIcon:
                                const Icon(Icons.access_time),
                            border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: editEndCtrl,
                          readOnly: true,
                          onTap: () async {
                            final p = editEndCtrl.text.split(':');
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                  hour: int.tryParse(p[0]) ?? 10,
                                  minute:
                                      int.tryParse(p[1]) ?? 0),
                            );
                            if (picked != null) {
                              editEndCtrl.text =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            }
                          },
                          decoration: InputDecoration(
                            labelText: 'End Time',
                            prefixIcon: const Icon(
                                Icons.access_time_filled),
                            border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final newSubject =
                              editSubjectCtrl.text.trim();
                          if (newSubject.isEmpty) {
                            _showSnack(
                                '❌ Subject cannot be empty',
                                Colors.red);
                            return;
                          }
                          if (isTemporary) {
                            await DatabaseHelper.instance
                                .updateSlot(TimetableSlot(
                              id: slot.id,
                              semesterId: slot.semesterId,
                              subject: newSubject,
                              day: slot.day,
                              startTime: editStartCtrl.text,
                              endTime: editEndCtrl.text,
                              isTemp: true,
                            ));
                            if (ctx.mounted) Navigator.pop(ctx);
                            _showSnack(
                                '🟠 Temp change applied! Tap 🔄 to revert.',
                                Colors.orange);
                          } else {
                            await DatabaseHelper.instance
                                .updateSlot(TimetableSlot(
                              id: slot.id,
                              semesterId: slot.semesterId,
                              subject: newSubject,
                              day: editDay,
                              startTime: editStartCtrl.text,
                              endTime: editEndCtrl.text,
                              isTemp: false,
                            ));
                            if (ctx.mounted) Navigator.pop(ctx);
                            _showSnack(
                                '✅ Class permanently updated!',
                                Colors.green);
                          }
                          await _loadSlots();
                          await _rescheduleNotifications();
                        },
                        icon: Icon(isTemporary
                            ? Icons.today
                            : Icons.save),
                        label: Text(isTemporary
                            ? 'Apply for This Week Only'
                            : 'Save Permanently'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isTemporary
                              ? Colors.orange
                              : const Color(0xFF6C63FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _rescheduleNotifications() async {
    await NotificationService.cancelAll();
    const dayNames = [
      'Mon','Tue','Wed','Thu','Fri','Sat','Sun'
    ];
    final today = dayNames[DateTime.now().weekday - 1];
    final slots = await DatabaseHelper.instance
        .getSlotsByDay(today, widget.semester.id!);
    for (final slot in slots) {
      final parts = slot.endTime.split(':');
      final now = DateTime.now();
      final end = DateTime(now.year, now.month, now.day,
          int.parse(parts[0]), int.parse(parts[1]));
      if (end.isAfter(now)) {
        await NotificationService.scheduleReminder(
          id: slot.id!,
          subject: slot.subject,
          classEndTime: end,
        );
      }
    }
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: color));
  }

  Future<void> _pickTime(TextEditingController ctrl) async {
    final parts = ctrl.text.split(':');
    final initial = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0);
    final picked =
        await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      ctrl.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, List<TimetableSlot>> grouped = {};
    for (final slot in _slots) {
      grouped.putIfAbsent(slot.subject, () => []).add(slot);
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My Timetable'),
            Text(widget.semester.name,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.normal)),
          ],
        ),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _subjectCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Subject Name',
                prefixIcon: const Icon(Icons.book_outlined),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Select Days:',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _days.map((d) {
                final isSelected = _selectedDays.contains(d);
                return FilterChip(
                  label: Text(d),
                  selected: isSelected,
                  onSelected: (val) => setState(() => val
                      ? _selectedDays.add(d)
                      : _selectedDays.remove(d)),
                  selectedColor: const Color(0xFF6C63FF),
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : Colors.black),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _startCtrl,
                  readOnly: true,
                  onTap: () => _pickTime(_startCtrl),
                  decoration: InputDecoration(
                    labelText: 'Start Time',
                    prefixIcon: const Icon(Icons.access_time),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _endCtrl,
                  readOnly: true,
                  onTap: () => _pickTime(_endCtrl),
                  decoration: InputDecoration(
                    labelText: 'End Time',
                    prefixIcon:
                        const Icon(Icons.access_time_filled),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addSlot,
                icon: const Icon(Icons.add),
                label: Text(_selectedDays.isEmpty
                    ? 'Select Days & Add Class'
                    : 'Add to: ${_selectedDays.join(", ")}'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: grouped.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(Icons.calendar_today,
                              size: 60, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('No classes added yet!',
                              style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16)),
                          Text('Fill the form above and tap Add.',
                              style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13)),
                        ],
                      ),
                    )
                  : ListView(
                      children: grouped.entries.map((entry) {
                        final subjectSlots = entry.value
                          ..sort((a, b) => _days
                              .indexOf(a.day)
                              .compareTo(_days.indexOf(b.day)));
                        return Card(
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(12)),
                          elevation: 3,
                          margin:
                              const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment
                                          .spaceBetween,
                                  children: [
                                    Text(entry.key,
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight:
                                                FontWeight.bold,
                                            color: Color(
                                                0xFF6C63FF))),
                                    Container(
                                      padding: const EdgeInsets
                                          .symmetric(
                                              horizontal: 8,
                                              vertical: 3),
                                      decoration: BoxDecoration(
                                          color: const Color(
                                              0xFFEEF0FF),
                                          borderRadius:
                                              BorderRadius
                                                  .circular(20)),
                                      child: Text(
                                          '${subjectSlots.length}x/week',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(
                                                  0xFF6C63FF),
                                              fontWeight:
                                                  FontWeight
                                                      .w600)),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),
                                ...subjectSlots.map((slot) =>
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(
                                              bottom: 6),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment
                                                .spaceBetween,
                                        children: [
                                          Row(children: [
                                            Container(
                                              width: 48,
                                              padding: const EdgeInsets
                                                  .symmetric(
                                                  vertical: 4),
                                              decoration:
                                                  BoxDecoration(
                                                color: slot.isTemp
                                                    ? Colors.orange
                                                    : const Color(
                                                        0xFF6C63FF),
                                                borderRadius:
                                                    BorderRadius
                                                        .circular(
                                                            6),
                                              ),
                                              alignment:
                                                  Alignment.center,
                                              child: Text(
                                                  slot.day,
                                                  style: const TextStyle(
                                                      color: Colors
                                                          .white,
                                                      fontWeight:
                                                          FontWeight
                                                              .bold,
                                                      fontSize:
                                                          12)),
                                            ),
                                            const SizedBox(
                                                width: 10),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment
                                                      .start,
                                              children: [
                                                Text(
                                                    '${slot.startTime} – ${slot.endTime}',
                                                    style: const TextStyle(
                                                        fontSize:
                                                            14)),
                                                if (slot.isTemp)
                                                  const Text(
                                                      '🟠 Temporary',
                                                      style: TextStyle(
                                                          color: Colors
                                                              .orange,
                                                          fontSize:
                                                              11)),
                                              ],
                                            ),
                                          ]),
                                          Row(children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons
                                                      .edit_outlined,
                                                  color: Color(
                                                      0xFF6C63FF),
                                                  size: 20),
                                              onPressed: () =>
                                                  _showEditSheet(
                                                      slot),
                                            ),
                                            if (slot.isTemp)
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.undo,
                                                    color: Colors
                                                        .orange,
                                                    size: 20),
                                                tooltip:
                                                    'Revert to permanent',
                                                onPressed: () =>
                                                    _showRevertDialog(
                                                        slot),
                                              ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons
                                                      .delete_outline,
                                                  color:
                                                      Colors.red,
                                                  size: 20),
                                              onPressed: () =>
                                                  _deleteSlot(
                                                      slot.id!),
                                            ),
                                          ]),
                                        ],
                                      ),
                                    )),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}