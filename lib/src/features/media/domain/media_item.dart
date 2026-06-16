import 'package:equatable/equatable.dart';

enum MediaType {
  pdf,
  audio,
  image,
  link,
  other,
}

class MediaItem extends Equatable {
  final String id;
  final String title;
  final MediaType type;
  final String url;
  final String authorName;
  final DateTime uploadDate;
  final String? fileSize; // e.g. "2.4 MB"
  final String? addedBy;

  const MediaItem({
    required this.id,
    required this.title,
    required this.type,
    required this.url,
    required this.authorName,
    required this.uploadDate,
    this.fileSize,
    this.addedBy,
  });

  @override
  List<Object?> get props => [id, title, type, url, authorName, uploadDate, fileSize, addedBy];
}
