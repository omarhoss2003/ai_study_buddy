/// Represents a study note uploaded by the user
class StudyNote {
  final String id;
  final String title;
  final String filePath;
  final String? extractedText;
  final DateTime createdAt;
  final DateTime? lastModified;
  final String fileType; // 'image', 'pdf', 'text'

  StudyNote({
    required this.id,
    required this.title,
    required this.filePath,
    this.extractedText,
    required this.createdAt,
    this.lastModified,
    required this.fileType,
  });

  /// Convert from Map (from database)
  factory StudyNote.fromMap(Map<String, dynamic> map) {
    return StudyNote(
      id: map['id'] as String,
      title: map['title'] as String,
      filePath: map['filePath'] as String,
      extractedText: map['extractedText'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      lastModified: map['lastModified'] != null
          ? DateTime.parse(map['lastModified'] as String)
          : null,
      fileType: map['fileType'] as String,
    );
  }

  /// Convert to Map (for database storage)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'filePath': filePath,
      'extractedText': extractedText,
      'createdAt': createdAt.toIso8601String(),
      'lastModified': lastModified?.toIso8601String(),
      'fileType': fileType,
    };
  }

  /// Create a copy with updated fields
  StudyNote copyWith({
    String? id,
    String? title,
    String? filePath,
    String? extractedText,
    DateTime? createdAt,
    DateTime? lastModified,
    String? fileType,
  }) {
    return StudyNote(
      id: id ?? this.id,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      extractedText: extractedText ?? this.extractedText,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      fileType: fileType ?? this.fileType,
    );
  }
}
