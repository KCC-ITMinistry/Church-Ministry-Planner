import 'package:equatable/equatable.dart';

class ServiceEvent extends Equatable {
  final String id;
  final String title;
  final DateTime dateTime;
  final String? description;
  final String? addedBy;

  const ServiceEvent({
    required this.id,
    required this.title,
    required this.dateTime,
    this.description,
    this.addedBy,
  });

  ServiceEvent copyWith({
    String? id,
    String? title,
    DateTime? dateTime,
    String? description,
    String? addedBy,
  }) {
    return ServiceEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      dateTime: dateTime ?? this.dateTime,
      description: description ?? this.description,
      addedBy: addedBy ?? this.addedBy,
    );
  }

  @override
  List<Object?> get props => [id, title, dateTime, description, addedBy];
}
