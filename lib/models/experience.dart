import 'package:cloud_firestore/cloud_firestore.dart';

enum EmploymentType {
  fullTime,
  partTime,
  contract,
  internship,
  freelance,
}

class Experience {
  String id;
  String title;
  String employer;
  DateTime fromDate;
  DateTime? toDate;
  String cityName;
  String country;
  EmploymentType employmentType;

  Experience({
    required this.id,
    required this.title,
    required this.employer,
    required this.fromDate,
    this.toDate,
    required this.cityName,
    required this.country,
    required this.employmentType,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'employer': employer,
      'fromDate': Timestamp.fromDate(fromDate),
      'toDate': toDate != null ? Timestamp.fromDate(toDate!) : null,
      'cityName': cityName,
      'country': country,
      'employmentType': employmentType.toString().split('.').last,
    };
  }

  factory Experience.fromMap(Map<String, dynamic> map) {
    EmploymentType getEmploymentType(String? typeStr) {
      if (typeStr == null) return EmploymentType.fullTime;

      try {
        return EmploymentType.values.firstWhere(
              (e) => e.toString().split('.').last == typeStr,
          orElse: () => EmploymentType.fullTime,
        );
      } catch (_) {
        return EmploymentType.fullTime;
      }
    }

    return Experience(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      employer: map['employer'] ?? '',
      fromDate: (map['fromDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      toDate: (map['toDate'] as Timestamp?)?.toDate(),
      cityName: map['cityName'] ?? '',
      country: map['country'] ?? '',
      employmentType: getEmploymentType(map['employmentType']),
    );
  }

  factory Experience.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Experience.fromMap({
      'id': doc.id,
      ...data,
    });
  }
}
