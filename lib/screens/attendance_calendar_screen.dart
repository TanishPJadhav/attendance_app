import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/semester.dart';

class AttendanceCalendarScreen extends StatefulWidget {
  final Semester semester;
  const AttendanceCalendarScreen({super.key, required this.semester});

  @override
  State<AttendanceCalendarScreen> createState() =>
      _AttendanceCalendarScreenState();
}

class _AttendanceCalendarScreenState extends State<AttendanceCalendarScreen> {
  CalendarFormat _format = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  final Map<DateTime, List<AttendanceRecord>> _events = {};
  List<AttendanceRecord> _selectedDayRecords = [];

  @override
  void initState() {
    super.initState();
    _loadAllAttendance();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _loadAllAttendance() async {
    final database = await DatabaseHelper.instance.db;
    final maps = await database.query('attendance');
    final all = maps.map((m) => AttendanceRecord.fromMap(m)).toList();

    final map = <DateTime, List<AttendanceRecord>>{};
    for (final r in all) {
      final parts = r.date.split('-');
      if (parts.length != 3) continue;
      final key = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      map.putIfAbsent(key, () => []).add(r);
    }

    setState(() {
      _events
        ..clear()
        ..addAll(map);
      _selectedDayRecords = _events[_dateOnly(_selectedDay)] ?? [];
    });
  }

  List<AttendanceRecord> _getEventsForDay(DateTime day) =>
      _events[_dateOnly(day)] ?? [];

  Color _dayColor(DateTime day) {
    final events = _getEventsForDay(day);
    if (events.isEmpty) return Colors.transparent;
    final present = events.where((e) => e.status == 'present').length;
    final absent = events.where((e) => e.status == 'absent').length;
    if (present > 0 && absent == 0) return Colors.green.withValues(alpha: 0.6);
    if (absent > 0 && present == 0) return Colors.red.withValues(alpha: 0.6);
    return Colors.orange.withValues(alpha: 0.6);
  }

  // ✅ Delete an attendance record
  Future<void> _deleteRecord(AttendanceRecord record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Record'),
        content: Text(
            'Delete attendance for ${record.subject} on ${record.date}?\nThis cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.deleteAttendance(record.id!);
      await _loadAllAttendance();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('🗑 Record deleted'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  // ✅ Toggle status present ↔ absent
  Future<void> _toggleStatus(AttendanceRecord record) async {
    final newStatus =
        record.status == 'present' ? 'absent' : 'present';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Status'),
        content: Text(
            'Change ${record.subject} from "${record.status}" to "$newStatus"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Change to $newStatus',
              style: TextStyle(
                  color: newStatus == 'present'
                      ? Colors.green
                      : Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance
          .updateAttendanceStatus(record.id!, newStatus);
      await _loadAllAttendance();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '✅ ${record.subject} changed to $newStatus'),
          backgroundColor:
              newStatus == 'present' ? Colors.green : Colors.red,
        ));
      }
    }
  }

  // ✅ Show bottom sheet with options
  void _showOptions(AttendanceRecord record) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              record.subject,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${record.date}  •  ${record.time}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // Current status badge
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: record.status == 'present'
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: record.status == 'present'
                      ? Colors.green
                      : Colors.red,
                ),
              ),
              child: Text(
                'Currently: ${record.status.toUpperCase()}',
                style: TextStyle(
                  color: record.status == 'present'
                      ? Colors.green
                      : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Toggle button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _toggleStatus(record);
                },
                icon: const Icon(Icons.swap_horiz),
                label: Text(
                  record.status == 'present'
                      ? 'Change to Absent'
                      : 'Change to Present',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: record.status == 'present'
                      ? Colors.red
                      : Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Delete button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _deleteRecord(record);
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text('Delete This Record',
                    style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Calendar'),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadAllAttendance),
        ],
      ),
      body: Column(
        children: [
          // Legend
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot(Colors.green, 'All Present'),
                const SizedBox(width: 16),
                _legendDot(Colors.red, 'All Absent'),
                const SizedBox(width: 16),
                _legendDot(Colors.orange, 'Mixed'),
              ],
            ),
          ),

          TableCalendar<AttendanceRecord>(
            firstDay: DateTime.utc(2024, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _format,
            eventLoader: _getEventsForDay,
            selectedDayPredicate: (day) =>
                _dateOnly(day) == _dateOnly(_selectedDay),
            startingDayOfWeek: StartingDayOfWeek.monday,
            calendarStyle:
                const CalendarStyle(outsideDaysVisible: false),
            headerStyle: const HeaderStyle(
                formatButtonVisible: true, titleCentered: true),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = _dateOnly(selectedDay);
                _focusedDay = focusedDay;
                _selectedDayRecords = _getEventsForDay(selectedDay);
              });
            },
            onFormatChanged: (f) => setState(() => _format = f),
            onPageChanged: (d) => _focusedDay = d,
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                final bg = _dayColor(day);
                return Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      color: bg, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('${day.day}',
                      style: const TextStyle(fontSize: 14)),
                );
              },
              todayBuilder: (context, day, focusedDay) {
                final bg = _dayColor(day);
                return Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: bg == Colors.transparent
                        ? const Color(0xFF6C63FF)
                            .withValues(alpha: 0.2)
                        : bg,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFF6C63FF)),
                  ),
                  alignment: Alignment.center,
                  child: Text('${day.day}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                );
              },
              selectedBuilder: (context, day, focusedDay) {
                return Container(
                  margin: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                      color: Color(0xFF6C63FF),
                      shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('${day.day}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                );
              },
            ),
          ),

          const Divider(),

          // Selected day header
          if (_selectedDayRecords.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    'Tap any record to edit or delete',
                    style: TextStyle(
                        color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),

          // Records list
          Expanded(
            child: _selectedDayRecords.isEmpty
                ? const Center(
                    child: Text(
                      'No records for this day.\nTap a colored date to view records.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  )
                : ListView.builder(
                    itemCount: _selectedDayRecords.length,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    itemBuilder: (context, index) {
                      final r = _selectedDayRecords[index];
                      final isPresent = r.status == 'present';
                      return Card(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isPresent
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            child: Icon(
                              isPresent
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              color: isPresent
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                          title: Text(r.subject,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text('Time: ${r.time}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isPresent ? 'Present' : 'Absent',
                                style: TextStyle(
                                    color: isPresent
                                        ? Colors.green
                                        : Colors.red,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.more_vert,
                                  color: Colors.grey),
                            ],
                          ),
                          // ✅ Tap to open options
                          onTap: () => _showOptions(r),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
                color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
