class ProfileSummary {
  final String title;
  final String description;
  final String? videoUrl;
  final String? pictureUrl;

  ProfileSummary({
    required this.title,
    required this.description,
    this.videoUrl,
    this.pictureUrl,
  });

  factory ProfileSummary.fromMap(Map<String, dynamic> map) {
    return ProfileSummary(
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      videoUrl: map['videoUrl']?.toString(),
      pictureUrl: map['pictureUrl']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'videoUrl': videoUrl,
      'pictureUrl': pictureUrl,
    };
  }
}
