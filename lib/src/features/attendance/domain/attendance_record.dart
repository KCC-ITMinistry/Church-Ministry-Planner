import 'package:equatable/equatable.dart';

class AttendanceRecord extends Equatable {
  final String id;
  final String serviceId;
  final String memberId;
  final DateTime checkInTime;
  final DateTime? checkOutTime;
  final bool isAutoCheckout;

  const AttendanceRecord({
    required this.id,
    required this.serviceId,
    required this.memberId,
    required this.checkInTime,
    this.checkOutTime,
    this.isAutoCheckout = false,
  });

  @override
  List<Object?> get props => [id, serviceId, memberId, checkInTime, checkOutTime, isAutoCheckout];
}
