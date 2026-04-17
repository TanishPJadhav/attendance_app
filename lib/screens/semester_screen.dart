import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/semester.dart';

class SemesterScreen extends StatefulWidget {
  final Function(int semesterId) onSemesterChanged;
  const SemesterScreen({super.key, required this.onSemesterChanged});

  @override
  State<SemesterScreen> createState() => _SemesterScreenState();
}

class _SemesterScreenState extends State<SemesterScreen> {
  List<Semester> _semesters = [];
  Semester? _active;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await DatabaseHelper.instance.getAllSemesters();
    final active = await DatabaseHelper.instance.getActiveSemester();
    setState(() {
      _semesters = all;
      _active = active;
    });
  }

  String _fmt(String date) {
    if (date.isEmpty) return '';
    final parts = date.split('-');
    if (parts.length != 3) return date;
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${parts[2]} ${months[int.parse(parts[1]) - 1]} ${parts[0]}';
  }

  String dateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _showAddEditSheet({Semester? existing}) async {
    final nameCtrl =
        TextEditingController(text: existing?.name ?? '');
    DateTime startDate = existing != null
        ? DateTime.parse(existing.startDate)
        : DateTime.now();
    DateTime endDate = existing != null
        ? DateTime.parse(existing.endDate)
        : DateTime.now().add(const Duration(days: 120));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) => Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null
                      ? 'New Semester'
                      : 'Edit Semester',
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Semester Name',
                    hintText: 'e.g. Semester 3, Spring 2026',
                    prefixIcon:
                        const Icon(Icons.school_outlined),
                    border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 14),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today,
                      color: Color(0xFF6C63FF)),
                  title: const Text('Start Date'),
                  subtitle: Text(_fmt(dateStr(startDate))),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: startDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setSheet(() => startDate = picked);
                    }
                  },
                ),
                const Divider(height: 0),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event,
                      color: Color(0xFF6C63FF)),
                  title: const Text('End Date'),
                  subtitle: Text(_fmt(dateStr(endDate))),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: endDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setSheet(() => endDate = picked);
                    }
                  },
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(
                          content:
                              Text('❌ Enter a semester name'),
                          backgroundColor: Colors.red,
                        ));
                        return;
                      }
                      if (existing == null) {
                        final isFirst = _semesters.isEmpty;
                        final newSem = Semester(
                          name: name,
                          startDate: dateStr(startDate),
                          endDate: dateStr(endDate),
                          isActive: isFirst,
                        );
                        final id = await DatabaseHelper.instance
                            .insertSemester(newSem);
                        if (isFirst) {
                          await DatabaseHelper.instance
                              .setActiveSemester(id);
                          widget.onSemesterChanged(id);
                        }
                      } else {
                        await DatabaseHelper.instance
                            .updateSemester(Semester(
                          id: existing.id,
                          name: name,
                          startDate: dateStr(startDate),
                          endDate: dateStr(endDate),
                          isActive: existing.isActive,
                        ));
                      }
                      await _load();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: Icon(existing == null
                        ? Icons.add
                        : Icons.save),
                    label: Text(existing == null
                        ? 'Create Semester'
                        : 'Save Changes'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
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
  }

  Future<void> _deleteSemester(Semester sem) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Semester'),
        content: Text(
            'Delete "${sem.name}"?\n\nAll timetable and attendance data for this semester will be permanently deleted.'),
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
      final wasActive = _active?.id == sem.id;
      await DatabaseHelper.instance.deleteSemester(sem.id!);
      await _load();
      if (wasActive) {
        final remaining =
            await DatabaseHelper.instance.getAllSemesters();
        if (remaining.isNotEmpty) {
          await DatabaseHelper.instance
              .setActiveSemester(remaining.first.id!);
          widget.onSemesterChanged(remaining.first.id!);
          await _load();
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('🗑 Semester deleted'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Semesters'),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEditSheet(),
            tooltip: 'New Semester',
          ),
        ],
      ),
      body: _semesters.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🎓',
                      style: TextStyle(fontSize: 52)),
                  const SizedBox(height: 12),
                  const Text('No semesters yet',
                      style: TextStyle(
                          fontSize: 18, color: Colors.grey)),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showAddEditSheet(),
                    icon: const Icon(Icons.add),
                    label: const Text('Create First Semester'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _semesters.length,
              itemBuilder: (ctx, i) {
                final sem = _semesters[i];
                final isActive = sem.id == _active?.id;
                return Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: isActive ? 4 : 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      await DatabaseHelper.instance
                          .setActiveSemester(sem.id!);
                      widget.onSemesterChanged(sem.id!);
                      await _load();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(
                        content: Text(
                            '✅ Switched to ${sem.name}'),
                        backgroundColor: Colors.green,
                      ));
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? const Color(0xFF6C63FF)
                                  : Colors.grey.shade200,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isActive
                                  ? Icons.check
                                  : Icons.school_outlined,
                              color: isActive
                                  ? Colors.white
                                  : Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Flexible(
                                    child: Text(sem.name,
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight:
                                                FontWeight.bold,
                                            color: isActive
                                                ? const Color(
                                                    0xFF6C63FF)
                                                : Colors
                                                    .black87)),
                                  ),
                                  if (isActive) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets
                                          .symmetric(
                                              horizontal: 8,
                                              vertical: 2),
                                      decoration:
                                          BoxDecoration(
                                        color: const Color(
                                            0xFF6C63FF),
                                        borderRadius:
                                            BorderRadius
                                                .circular(20),
                                      ),
                                      child: const Text(
                                          'Active',
                                          style: TextStyle(
                                              color:
                                                  Colors.white,
                                              fontSize: 11,
                                              fontWeight:
                                                  FontWeight
                                                      .bold)),
                                    ),
                                  ],
                                ]),
                                const SizedBox(height: 4),
                                Text(
                                  '${_fmt(sem.startDate)} → ${_fmt(sem.endDate)}',
                                  style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                                Icons.edit_outlined,
                                color: Color(0xFF6C63FF),
                                size: 20),
                            onPressed: () =>
                                _showAddEditSheet(
                                    existing: sem),
                          ),
                          IconButton(
                            icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 20),
                            onPressed: () =>
                                _deleteSemester(sem),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}