class DownloadLink {
  final String type; // 'dubbed' | 'subtitle' | 'none' | 'audio'
  final String quality;
  final String url;
  final String? season;
  final String? episode;
  final String? kmLink;
  final String? spec;
  final num? sizeMb;
  final String? sizeText;
  final int? minutes;
  final int? episodeTo;
  final String? label;
  final int? seasonIndex;

  const DownloadLink({
    required this.type,
    required this.quality,
    required this.url,
    this.season,
    this.episode,
    this.kmLink,
    this.spec,
    this.sizeMb,
    this.sizeText,
    this.minutes,
    this.episodeTo,
    this.label,
    this.seasonIndex,
  });

  factory DownloadLink.fromJson(Map<String, dynamic> json) {
    return DownloadLink(
      type: json['type'] ?? 'subtitle',
      quality: json['quality'] ?? '',
      url: json['url'] ?? '',
      season: json['season'],
      episode: json['episode'],
      kmLink: json['kmLink'],
      spec: json['spec'],
      sizeMb: json['sizeMb'] is num
          ? json['sizeMb'] as num
          : num.tryParse('${json['sizeMb'] ?? ''}'),
      sizeText: json['sizeText'],
      minutes: json['minutes'] is int
          ? json['minutes'] as int
          : int.tryParse('${json['minutes'] ?? ''}'),
      episodeTo: json['episodeTo'] is int
          ? json['episodeTo'] as int
          : int.tryParse('${json['episodeTo'] ?? ''}'),
      label: json['label'],
      seasonIndex: json['seasonIndex'] is int
          ? json['seasonIndex'] as int
          : int.tryParse('${json['seasonIndex'] ?? ''}'),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type,
        'quality': quality,
        'url': url,
        'season': season,
        'episode': episode,
        'kmLink': kmLink,
        'spec': spec,
        'sizeMb': sizeMb,
        'sizeText': sizeText,
        'minutes': minutes,
        'episodeTo': episodeTo,
        'label': label,
        'seasonIndex': seasonIndex,
      };
}
