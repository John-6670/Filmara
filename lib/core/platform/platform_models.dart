class ScannedPlayer {
  final String id;
  final String label;
  final String? iconBase64;

  const ScannedPlayer({
    required this.id,
    required this.label,
    this.iconBase64,
  });

  factory ScannedPlayer.fromJson(Map<String, dynamic> json) => ScannedPlayer(
        id: (json['package'] ?? json['id'] ?? '').toString(),
        label: (json['label'] ?? json['package'] ?? json['id'] ?? '').toString(),
        iconBase64: json['iconPng'] as String? ?? json['iconBase64'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'package': id,
        'label': label,
      };
}

class DeviceProfile {
  final bool isTv;
  final bool isQuest;
  final List<String> abis;

  const DeviceProfile({
    this.isTv = false,
    this.isQuest = false,
    this.abis = const [],
  });

  bool get isLeanback => isTv || isQuest;
}

enum OpenVideoResult {
  ok,
  notFound,
  noPlayer,
  error,
}
