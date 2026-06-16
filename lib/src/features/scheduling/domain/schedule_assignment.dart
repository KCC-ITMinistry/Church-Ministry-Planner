import 'package:equatable/equatable.dart';

enum AssignmentStatus {
  pending,
  confirmed,
  declined,
}

class ScheduleAssignment extends Equatable {
  final String id;
  final String serviceId;
  final String teamId;
  final String teamName; // Added
  final String memberId;
  final String memberName; // Denormalized for display convenience in mock
  final String role;
  final AssignmentStatus status;
  final String serviceTitle;
  final DateTime? serviceDateTime;
  final String? serviceDescription;
  final DateTime? checkInTime; 
  final String? addedBy;

  const ScheduleAssignment({
    required this.id,
    required this.serviceId,
    required this.teamId,
    this.teamName = 'Unknown Team', // Added with default
    required this.memberId,
    required this.memberName,
    required this.role,
    this.status = AssignmentStatus.pending,
    this.serviceTitle = 'Service',
    this.serviceDateTime,
    this.serviceDescription,
    this.checkInTime, 
    this.addedBy,
  });

  ScheduleAssignment copyWith({
    String? id,
    String? serviceId,
    String? teamId,
    String? teamName, // Added
    String? memberId,
    String? memberName,
    String? role,
    AssignmentStatus? status,
    String? serviceTitle,
    DateTime? serviceDateTime,
    String? serviceDescription,
    DateTime? checkInTime, 
    String? addedBy,
  }) {
    return ScheduleAssignment(
      id: id ?? this.id,
      serviceId: serviceId ?? this.serviceId,
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName, // Added
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      role: role ?? this.role,
      status: status ?? this.status,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      serviceDateTime: serviceDateTime ?? this.serviceDateTime,
      serviceDescription: serviceDescription ?? this.serviceDescription,
      checkInTime: checkInTime ?? this.checkInTime, 
      addedBy: addedBy ?? this.addedBy,
    );
  }

  @override
  List<Object?> get props => [id, serviceId, teamId, teamName, memberId, memberName, role, status, serviceTitle, serviceDateTime, serviceDescription, checkInTime, addedBy];
}
