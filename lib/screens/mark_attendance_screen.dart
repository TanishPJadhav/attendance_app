import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/timetable_slot.dart';
import '../models/attendance_record.dart';
import '../models/semester.dart';

class MarkAttendanceScreen extends StatefulWidget {
  final Semester semester;
  const MarkAttendanceScreen({super.key, required this.semester});

  @override
  State<MarkAttendanceScreen> createState() =>
      _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState
    extends State<MarkAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  List<TimetableSlot> _daySlots = [];
  List<int> _markedSlotIds = [];

  static const _dayNames = [
    'Mon','Tue','Wed','Thu','Fri','Sat','Sun'
  ];

  String get _dayCode =>
      _dayNames[_selectedDate.weekday - 1];

  String get _dateKey =>
      '${_selectedDate.year}-'
      '${_selectedDate.month.toString().padLeft(2, '0')}-'
      '${_selectedDate.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _loadForSelectedDate();
  }

  @override
  void didUpdateWidget(MarkAttendanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.semester.id != widget.semester.id) {
      _loadForSelectedDate();
    }
  }

  Future<void> _loadForSelectedDate() async {
    final slots = await DatabaseHelper.instance
        .getSlotsByDay(_dayCode, widget.semester.id!);
    final records = await DatabaseHelper.instance
        .getAttendanceByDate(_dateKey, widget.semester.id!);
    setState(() {
      _daySlots = slots;
      _markedSlotIds = records.map((r) => r.slotId).toList();
    });
  }

  Future<void> _markAttendance(
      TimetableSlot slot, String status) async {
    final record = AttendanceRecord(
      semesterId: widget.semester.id,
      slotId: slot.id!,
      subject: slot.subject,
      status: status,
      date: _dateKey,
      time: slot.startTime,
    );
    await DatabaseHelper.instance.insertAttendance(record);
    await _loadForSelectedDate();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '${status == "present" ? "✅" : "❌"} ${slot.subject} marked as $status'),
        backgroundColor:
            status == 'present' ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ));
    }
  }

  String _prettyDate(DateTime d) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    const days = [
      'Monday','Tuesday','Wednesday','Thursday',
      'Friday','Saturday','Sunday'
    ];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  void _changeDay(int delta) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: delta));
    });
    _loadForSelectedDate();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadForSelectedDate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _daySlots.length - _markedSlotIds.length;
    final isToday =
        DateTime.now().year == _selectedDate.year &&
        DateTime.now().month == _selectedDate.month &&
        DateTime.now().day == _selectedDate.day;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mark Attendance'),
            Text(widget.semester.name,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal)),
          ],
        ),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadForSelectedDate),
        ],
      ),
      body: Column(
        children: [
          // Date selector bar
          Container(
            color: const Color(0xFFEEF0FF),
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _changeDay(-1),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: _pickDate,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        _prettyDate(_selectedDate),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isToday
                            ? 'Today • $_dayCode'
                            : _dayCode,
                        style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _changeDay(1),
              ),
            ]),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 8),
            child: Row(children: [
              const Icon(Icons.info_outline,
                  size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _daySlots.isEmpty
                      ? 'No classes in timetable for this day.'
                      : 'Classes: ${_daySlots.length} • Marked: ${_markedSlotIds.length} • Pending: $pending',
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 12),
                ),
              ),
            ]),
          ),

          Expanded(
            child: _daySlots.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('📅',
                            style: TextStyle(fontSize: 52)),
                        const SizedBox(height: 8),
                        Text(
                          'No classes for $_dayCode',
                          style: const TextStyle(
                              fontSize: 18, color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Change timetable or choose another date.',
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadForSelectedDate,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _daySlots.length,
                      itemBuilder: (ctx, i) {
                        final slot = _daySlots[i];
                        final isMarked =
                            _markedSlotIds.contains(slot.id);
                        return Card(
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(14)),
                          elevation: 3,
                          margin:
                              const EdgeInsets.only(bottom: 14),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment
                                          .spaceBetween,
                                  children: [
                                    Text(slot.subject,
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight:
                                                FontWeight.bold)),
                                    Container(
                                      padding: const EdgeInsets
                                          .symmetric(
                                              horizontal: 10,
                                              vertical: 4),
                                      decoration: BoxDecoration(
                                          color: const Color(
                                              0xFFEEF0FF),
                                          borderRadius:
                                              BorderRadius
                                                  .circular(20)),
                                      child: Text(
                                        '${slot.startTime} – ${slot.endTime}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color:
                                                Color(0xFF6C63FF)),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                isMarked
                                    ? Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets
                                            .symmetric(
                                            vertical: 10),
                                        decoration: BoxDecoration(
                                          color:
                                              Colors.green.shade50,
                                          borderRadius:
                                              BorderRadius
                                                  .circular(8),
                                          border: Border.all(
                                              color: Colors.green),
                                        ),
                                        child: const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment
                                                  .center,
                                          children: [
                                            Icon(
                                                Icons.check_circle,
                                                color: Colors.green),
                                            SizedBox(width: 8),
                                            Text(
                                                'Attendance Marked',
                                                style: TextStyle(
                                                    color:
                                                        Colors.green,
                                                    fontWeight:
                                                        FontWeight
                                                            .w600)),
                                          ],
                                        ),
                                      )
                                    : Row(children: [
                                        Expanded(
                                          child:
                                              ElevatedButton.icon(
                                            onPressed: () =>
                                                _markAttendance(
                                                    slot, 'present'),
                                            icon: const Icon(
                                                Icons.check,
                                                size: 18),
                                            label: const Text(
                                                'Present'),
                                            style: ElevatedButton
                                                .styleFrom(
                                              backgroundColor:
                                                  Colors.green,
                                              foregroundColor:
                                                  Colors.white,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius
                                                          .circular(
                                                              8)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child:
                                              ElevatedButton.icon(
                                            onPressed: () =>
                                                _markAttendance(
                                                    slot, 'absent'),
                                            icon: const Icon(
                                                Icons.close,
                                                size: 18),
                                            label: const Text(
                                                'Absent'),
                                            style: ElevatedButton
                                                .styleFrom(
                                              backgroundColor:
                                                  Colors.red,
                                              foregroundColor:
                                                  Colors.white,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius
                                                          .circular(
                                                              8)),
                                            ),
                                          ),
                                        ),
                                      ]),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}