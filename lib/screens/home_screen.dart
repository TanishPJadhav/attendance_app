import 'package:flutter/material.dart';
import '../models/semester.dart';
import '../db/database_helper.dart';

class HomeScreen extends StatefulWidget {
  final Semester semester;
  const HomeScreen({super.key, required this.semester});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _totalClasses = 0;
  int _presentCount = 0;
  int _absentCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.semester.id != widget.semester.id) {
      _loadStats();
    }
  }

  Future<void> _loadStats() async {
    final records = await DatabaseHelper.instance
        .getAllAttendance(widget.semester.id!);
    setState(() {
      _totalClasses = records.length;
      _presentCount =
          records.where((r) => r.status == 'present').length;
      _absentCount =
          records.where((r) => r.status == 'absent').length;
    });
  }

  double get _percentage => _totalClasses == 0
      ? 0
      : (_presentCount / _totalClasses * 100);

  int _classesNeeded() {
    int x = 0;
    while ((_presentCount + x) / (_totalClasses + x) < 0.75) {
      x++;
      if (x > 1000) break;
    }
    return x;
  }

  String _fmtDate(String date) {
    if (date.isEmpty) return '';
    final parts = date.split('-');
    if (parts.length != 3) return date;
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${parts[2]} ${months[int.parse(parts[1]) - 1]}';
  }

  Widget _statCard(
      String label, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text('$value',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Attendance Tracker'),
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
              onPressed: _loadStats),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Semester banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF9C94FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.school,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(widget.semester.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 6),
                    Text(
                      '${_fmtDate(widget.semester.startDate)}  →  ${_fmtDate(widget.semester.endDate)}',
                      style: TextStyle(
                          color:
                              Colors.white.withValues(alpha: 0.85),
                          fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_percentage.toStringAsFixed(1)}% Attendance',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                        Text(
                          '$_presentCount / $_totalClasses',
                          style: TextStyle(
                              color: Colors.white
                                  .withValues(alpha: 0.85),
                              fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: _totalClasses == 0
                            ? 0
                            : _presentCount / _totalClasses,
                        minHeight: 10,
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.3),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(
                          _percentage >= 75
                              ? Colors.greenAccent
                              : Colors.redAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Stats row
              Row(children: [
                Expanded(
                    child: _statCard('Total', _totalClasses,
                        Icons.class_, Colors.blue)),
                const SizedBox(width: 12),
                Expanded(
                    child: _statCard('Present', _presentCount,
                        Icons.check_circle, Colors.green)),
                const SizedBox(width: 12),
                Expanded(
                    child: _statCard('Absent', _absentCount,
                        Icons.cancel, Colors.red)),
              ]),
              const SizedBox(height: 20),

              // Status card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _percentage >= 75
                      ? Colors.green.shade50
                      : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _percentage >= 75
                        ? Colors.green.shade200
                        : Colors.red.shade200,
                  ),
                ),
                child: Row(children: [
                  Icon(
                    _percentage >= 75
                        ? Icons.thumb_up
                        : Icons.warning_amber,
                    color: _percentage >= 75
                        ? Colors.green
                        : Colors.red,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          _percentage >= 75
                              ? 'Great Attendance! 🎉'
                              : 'Attendance Below 75%! ⚠️',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: _percentage >= 75
                                  ? Colors.green.shade700
                                  : Colors.red.shade700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _percentage >= 75
                              ? 'Keep it up! You\'re on track.'
                              : 'You need to attend more classes.',
                          style: TextStyle(
                              fontSize: 12,
                              color: _percentage >= 75
                                  ? Colors.green.shade600
                                  : Colors.red.shade600),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 20),

              // Classes needed
              if (_percentage < 75 && _totalClasses > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Colors.orange.shade200),
                  ),
                  child: Row(children: [
                    const Icon(Icons.info_outline,
                        color: Colors.orange),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'You need to attend ${_classesNeeded()} more classes to reach 75%.',
                        style: TextStyle(
                            color: Colors.orange.shade800,
                            fontSize: 13),
                      ),
                    ),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}