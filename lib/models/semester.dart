class Semester {
  int? id;
  String name;       // e.g. "Semester 1", "Spring 2026"
  String startDate;  // "yyyy-MM-dd"
  String endDate;    // "yyyy-MM-dd"
  bool isActive;     // only one active at a time

  Semester({
    this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.isActive = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'startDate': startDate,
        'endDate': endDate,
        'isActive': isActive ? 1 : 0,
      };

  factory Semester.fromMap(Map<String, dynamic> map) => Semester(
        id: map['id'],
        name: map['name'],
        startDate: map['startDate'],
        endDate: map['endDate'],
        isActive: (map['isActive'] ?? 0) == 1,
      );
}