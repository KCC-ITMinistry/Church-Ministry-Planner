import 'package:equatable/equatable.dart';

class Announcement extends Equatable {
  final String id;
  final String title;
  final String message;
  final DateTime dateTime;
  final String authorName;
  final String? authorId;

  const Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.dateTime,
    required this.authorName,
    this.authorId,
  });

  @override
  List<Object?> get props => [id, title, message, dateTime, authorName, authorId];
}
