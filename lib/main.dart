import 'package:flutter/material.dart';
import 'services/notification_service.dart';
import 'db/database_helper.dart';
import 'models/semester.dart';
import 'screens/home_screen.dart';
import 'screens/timetable_screen.dart';
import 'screens/mark_attendance_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/attendance_calendar_screen.dart';
import 'screens/semester_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const AttendanceApp());
}

class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Attendance Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme:
            ColorScheme.fromSeed(seedColor: const Color(0xFF6C63FF)),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  Semester? _activeSemester;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadActiveSemester();
  }

  Future<void> _loadActiveSemester() async {
    final sem = await DatabaseHelper.instance.getActiveSemester();
    setState(() {
      _activeSemester = sem;
      _loading = false;
    });
  }

  void _onSemesterChanged(int semesterId) {
    _loadActiveSemester();
    setState(() => _currentIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_activeSemester == null) {
      return SemesterScreen(onSemesterChanged: (id) {
        _onSemesterChanged(id);
      });
    }

    final screens = [
      HomeScreen(semester: _activeSemester!),
      TimetableScreen(semester: _activeSemester!),
      MarkAttendanceScreen(semester: _activeSemester!),
      DashboardScreen(semester: _activeSemester!),
      AttendanceCalendarScreen(semester: _activeSemester!),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) =>
            setState(() => _currentIndex = i),
        indicatorColor:
            const Color(0xFF6C63FF).withValues(alpha: 0.2),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.table_chart_outlined),
              selectedIcon: Icon(Icons.table_chart),
              label: 'Timetable'),
          NavigationDestination(
              icon: Icon(Icons.check_circle_outline),
              selectedIcon: Icon(Icons.check_circle),
              label: 'Mark'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Stats'),
          NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_today),
              label: 'Calendar'),
        ],
      ),
      floatingActionButton: FloatingActionButton.small(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        tooltip: 'Switch Semester',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SemesterScreen(
                  onSemesterChanged: _onSemesterChanged),
            ),
          ).then((_) => _loadActiveSemester());
        },
        child: const Icon(Icons.school),
      ),
    );
  }
}