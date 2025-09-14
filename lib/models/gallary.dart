class Gallary {
  final List<String>? pictureUrls;
  final List<String>? videoUrls;

  Gallary({
    this.pictureUrls,
    this.videoUrls,
  });

  factory Gallary.fromMap(Map<String, dynamic> data) {
    return Gallary(
      pictureUrls: (data['pictureUrls'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      videoUrls: (data['videoUrls'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pictureUrls': pictureUrls,
      'videoUrls': videoUrls,
    };
  }
  factory Gallary.empty() {
    return Gallary(pictureUrls: [], videoUrls: []);
  }
  // static empty() {}
}
