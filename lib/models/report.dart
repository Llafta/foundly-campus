class ReportType {
  static const lost = 'LOST';
  static const found = 'FOUND';
  static String opposite(String t) => t == lost ? found : lost;
}

class ReportStatus {
  static const open = 'OPEN';
  static const matched = 'MATCHED';
  static const resolved = 'RESOLVED';

  /// Non-terminal transitions; QR claim completion is the only resolve path.
  static bool canMove(String from, String to) =>
      (from == open && to == matched) || (from == matched && to == open);
}

class Report {
  final String id;
  final String type; // LOST or FOUND
  final String ownerUid;
  final String ownerName; // display name only - never the email
  final String category;
  final String title;
  final String description;
  final String location;
  final DateTime eventTime; // when it was lost / found
  final String status; // OPEN, MATCHED, RESOLVED
  final String activeClaimId; // verified claim bound to MATCHED / handover
  final String handoverNote; // public, safe note e.g. "kept at security desk"
  final DateTime createdAt;

  // Optional extras (GPS, camera + on-device AI). Old code that does not pass them still works.
  final double? lat;
  final double? lng;
  final List<String> imageLabels; // ML Kit labels of the photo
  final String photoThumb; // small base64 JPEG thumbnail ('' = no photo)

  const Report({
    required this.id,
    required this.type,
    required this.ownerUid,
    required this.ownerName,
    required this.category,
    required this.title,
    required this.description,
    required this.location,
    required this.eventTime,
    required this.status,
    this.activeClaimId = '',
    required this.handoverNote,
    required this.createdAt,
    this.lat,
    this.lng,
    this.imageLabels = const [],
    this.photoThumb = '',
  });

  bool get isLost => type == ReportType.lost;
  bool get hasGps => lat != null && lng != null;
  bool get hasPhoto => photoThumb.isNotEmpty;

  Report withStatus(String newStatus) => Report(
        id: id,
        type: type,
        ownerUid: ownerUid,
        ownerName: ownerName,
        category: category,
        title: title,
        description: description,
        location: location,
        eventTime: eventTime,
        status: newStatus,
        activeClaimId: activeClaimId,
        handoverNote: handoverNote,
        createdAt: createdAt,
        lat: lat,
        lng: lng,
        imageLabels: imageLabels,
        photoThumb: photoThumb,
      );

  Report withVerifiedClaim(String claimId) => Report(
        id: id,
        type: type,
        ownerUid: ownerUid,
        ownerName: ownerName,
        category: category,
        title: title,
        description: description,
        location: location,
        eventTime: eventTime,
        status: ReportStatus.matched,
        activeClaimId: claimId,
        handoverNote: handoverNote,
        createdAt: createdAt,
        lat: lat,
        lng: lng,
        imageLabels: imageLabels,
        photoThumb: photoThumb,
      );

  /// JSON used for the local SQLite cache and for offline (Nearby) sharing.
  /// The photo is left out by default because it is too big for Nearby payloads.
  Map<String, dynamic> toJson({bool withPhoto = false}) => {
        'id': id,
        'type': type,
        'ownerUid': ownerUid,
        'ownerName': ownerName,
        'category': category,
        'title': title,
        'description': description,
        'location': location,
        'eventTime': eventTime.millisecondsSinceEpoch,
        'status': status,
        'activeClaimId': activeClaimId,
        'handoverNote': handoverNote,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'lat': lat,
        'lng': lng,
        'imageLabels': imageLabels,
        if (withPhoto) 'photoThumb': photoThumb,
      };

  factory Report.fromJson(Map<String, dynamic> m) => Report(
        id: (m['id'] ?? '') as String,
        type: (m['type'] ?? '') as String,
        ownerUid: (m['ownerUid'] ?? '') as String,
        ownerName: (m['ownerName'] ?? '') as String,
        category: (m['category'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        description: (m['description'] ?? '') as String,
        location: (m['location'] ?? '') as String,
        eventTime: DateTime.fromMillisecondsSinceEpoch(
            ((m['eventTime'] ?? 0) as num).toInt()),
        status: (m['status'] ?? ReportStatus.open) as String,
        activeClaimId: (m['activeClaimId'] ?? '') as String,
        handoverNote: (m['handoverNote'] ?? '') as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            ((m['createdAt'] ?? 0) as num).toInt()),
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        imageLabels: ((m['imageLabels'] ?? const <dynamic>[]) as List)
            .map((e) => '$e')
            .toList(),
        photoThumb: (m['photoThumb'] ?? '') as String,
      );
}
