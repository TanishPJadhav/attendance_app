import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/semester.dart';

class DashboardScreen extends StatefulWidget {
  final Semester semester;
  const DashboardScreen({super.key, required this.semester});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, Map<String, int>> _subjectStats = {};

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  @override
  void didUpdateWidget(DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.semester.id != widget.semester.id) {
      _loadStats();
    }
  }

  Future<void> _loadStats() async {
    final subjects = await DatabaseHelper.instance
        .getAllSubjects(widget.semester.id!);
    final Map<String, Map<String, int>> stats = {};
    for (final subject in subjects) {
      final records = await DatabaseHelper.instance
          .getAttendanceBySubject(subject, widget.semester.id!);
      final present =
          records.where((r) => r.status == 'present').length;
      final absent =
          records.where((r) => r.status == 'absent').length;
      stats[subject] = {
        'present': present,
        'absent': absent,
        'total': records.length,
      };
    }
    setState(() => _subjectStats = stats);
  }

  double _pct(String subject) {
    final s = _subjectStats[subject]!;
    if (s['total'] == 0) return 0;
    return s['present']! / s['total']! * 100;
  }

  int _needed(Map<String, int> stats) {
    int x = 0;
    final p = stats['present']!;
    final t = stats['total']!;
    while ((p + x) / (t + x) < 0.75) {
      x++;
      if (x > 1000) break;
    }
    return x;
  }

  Widget _chip(String label, int value, Color color) {
    return Column(
      children: [
        Text('$value',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color)),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Subject Stats'),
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
      body: _subjectStats.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('📊', style: TextStyle(fontSize: 52)),
                  SizedBox(height: 12),
                  Text('No attendance data yet.',
                      style: TextStyle(
                          fontSize: 16, color: Colors.grey)),
                  Text('Mark attendance to see stats here.',
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey)),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: _subjectStats.entries.map((entry) {
                  final subject = entry.key;
                  final stats = entry.value;
                  final pct = _pct(subject);
                  final isLow = pct < 75;
                  return Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 3,
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(subject,
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight:
                                            FontWeight.bold)),
                              ),
                              Container(
                                padding: const EdgeInsets
                                    .symmetric(
                                        horizontal: 10,
                                        vertical: 4),
                                decoration: BoxDecoration(
                                  color: isLow
                                      ? Colors.red.shade50
                                      : Colors.green.shade50,
                                  borderRadius:
                                      BorderRadius.circular(20),
                                  border: Border.all(
                                      color: isLow
                                          ? Colors.red
                                          : Colors.green),
                                ),
                                child: Text(
                                  '${pct.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                      color: isLow
                                          ? Colors.red
                                          : Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: stats['total'] == 0
                                  ? 0
                                  : stats['present']! /
                                      stats['total']!,
                              minHeight: 8,
                              backgroundColor:
                                  Colors.grey.shade200,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(
                                isLow ? Colors.red : Colors.green,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceAround,
                            children: [
                              _chip('Present',
                                  stats['present']!, Colors.green),
                              _chip('Absent', stats['absent']!,
                                  Colors.red),
                              _chip('Total', stats['total']!,
                                  Colors.blue),
                            ],
                          ),
                          if (isLow && stats['total']! > 0) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                              child: Row(children: [
                                const Icon(Icons.warning_amber,
                                    color: Colors.red, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Need ${_needed(stats)} more classes to reach 75%',
                                  style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 12),
                                ),
                              ]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
    );
  }
}