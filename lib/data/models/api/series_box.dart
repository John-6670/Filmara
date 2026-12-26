import 'dart:math';

import '../media/download_link.dart';

class EpisodeFile {
  final int from;
  final int to;
  final String? label;
  final num? sizeMb;
  final int? minutes;
  final String server;
  final String path;
  final dynamic fileId;

  const EpisodeFile({
    required this.from,
    required this.to,
    this.label,
    this.sizeMb,
    this.minutes,
    required this.server,
    required this.path,
    this.fileId,
  });

  factory EpisodeFile.fromList(List<dynamic> l) {
    final fromVal = _toInt(l.isNotEmpty ? l[0] : null) ?? 0;
    final toVal = _toInt(l.length > 1 ? l[1] : null) ?? fromVal;
    final rawLabel = l.length > 2 ? l[2] : null;
    final labelVal = rawLabel is String && rawLabel.trim().isNotEmpty
        ? rawLabel.trim()
        : null;
    final sizeVal = l.length > 3 ? _toNum(l[3]) : null;
    final minVal = l.length > 4 ? _toInt(l[4]) : null;
    final serverVal = l.length > 5 ? '${l[5]}' : '';
    final pathVal = l.length > 6 ? '${l[6]}' : '';
    final fileIdVal = l.length > 7 ? l[7] : null;

    return EpisodeFile(
      from: fromVal,
      to: toVal,
      label: labelVal,
      sizeMb: sizeVal,
      minutes: minVal,
      server: serverVal,
      path: pathVal,
      fileId: fileIdVal,
    );
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static num? _toNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    return num.tryParse(v.toString());
  }
}

class QualityGroup {
  final String q;
  final String spec;
  final List<EpisodeFile> eps;

  const QualityGroup({
    required this.q,
    required this.spec,
    required this.eps,
  });

  factory QualityGroup.fromJson(Map<String, dynamic> json) {
    final rawEps = json['eps'] as List? ?? const [];
    return QualityGroup(
      q: (json['q'] ?? '').toString().trim(),
      spec: (json['spec'] ?? '').toString().trim(),
      eps: rawEps
          .whereType<List>()
          .map((e) => EpisodeFile.fromList(e))
          .toList(),
    );
  }
}

class SeasonBox {
  final Map<String, List<QualityGroup>> types;
  final Map<String, List<String>> note;

  const SeasonBox({
    required this.types,
    this.note = const {},
  });

  factory SeasonBox.fromJson(Map<String, dynamic> json) {
    final rawTypes = json['types'];
    final typesMap = <String, List<QualityGroup>>{};
    if (rawTypes is Map) {
      rawTypes.forEach((key, value) {
        if (value is List) {
          typesMap[key.toString()] = value
              .whereType<Map>()
              .map((g) => QualityGroup.fromJson(Map<String, dynamic>.from(g)))
              .toList();
        }
      });
    }

    final rawNote = json['note'];
    final noteMap = <String, List<String>>{};
    if (rawNote is Map) {
      rawNote.forEach((key, value) {
        if (value is List) {
          noteMap[key.toString()] = value.map((e) => e.toString().trim()).toList();
        }
      });
    }

    return SeasonBox(types: typesMap, note: noteMap);
  }
}

class SeriesBox {
  final Map<String, String> base;
  final String? play;
  final bool login;
  final List<SeasonBox> seasons;
  final List<String> seasonLabels;

  const SeriesBox({
    required this.base,
    this.play,
    this.login = false,
    required this.seasons,
    this.seasonLabels = const [],
  });

  factory SeriesBox.fromJson(
    Map<String, dynamic> json, {
    List<String>? seasonLabels,
  }) {
    final baseMap = <String, String>{};
    final rawBase = json['base'];
    if (rawBase is Map) {
      rawBase.forEach((k, v) {
        if (v != null) baseMap[k.toString()] = v.toString();
      });
    } else if (rawBase is List) {
      for (var i = 0; i < rawBase.length; i++) {
        if (rawBase[i] != null) {
          baseMap['$i'] = rawBase[i].toString();
        }
      }
    }

    final rawSeasons = json['seasons'] as List? ?? const [];
    final seasons = rawSeasons
        .whereType<Map>()
        .map((s) => SeasonBox.fromJson(Map<String, dynamic>.from(s)))
        .toList();

    return SeriesBox(
      base: baseMap,
      play: json['play']?.toString(),
      login: json['login'] == true,
      seasons: seasons,
      seasonLabels: seasonLabels ?? const [],
    );
  }

  int? get postIdFromPlay {
    if (play == null) return null;
    final match = RegExp(r'[?&]id=(\d+)').firstMatch(play!);
    return match != null ? int.tryParse(match.group(1)!) : null;
  }

  int get seasonCount => seasons.length;

  int get episodeCount {
    final distinct = <String>{};
    for (var sIdx = 0; sIdx < seasons.length; sIdx++) {
      for (final groups in seasons[sIdx].types.values) {
        for (final group in groups) {
          for (final ep in group.eps) {
            if (ep.label == null) {
              distinct.add('${sIdx}_${ep.from}_${ep.to}');
            }
          }
        }
      }
    }
    return distinct.length;
  }

  String? get status {
    if (seasons.isEmpty) return null;
    final lastNote = seasons.last.note;
    final sub = lastNote['sub'];
    if (sub != null && sub.isNotEmpty && sub.first.isNotEmpty) {
      return sub.first;
    }
    final dub = lastNote['dub'];
    if (dub != null && dub.isNotEmpty && dub.first.isNotEmpty) {
      return dub.first;
    }
    return null;
  }

  int? get medianMinutes {
    final mins = <int>[];
    for (final season in seasons) {
      for (final groups in season.types.values) {
        for (final group in groups) {
          for (final ep in group.eps) {
            final m = ep.minutes;
            if (m != null && m > 0) mins.add(m);
          }
        }
      }
    }
    if (mins.isEmpty) return null;
    mins.sort();
    final mid = mins.length ~/ 2;
    if (mins.length.isOdd) return mins[mid];
    return ((mins[mid - 1] + mins[mid]) / 2).round();
  }

  List<DownloadLink> toDownloadLinks({Random? random}) {
    final rng = random ?? Random();
    final links = <DownloadLink>[];

    for (var sIdx = 0; sIdx < seasons.length; sIdx++) {
      final season = seasons[sIdx];
      final seasonLabel = sIdx < seasonLabels.length && seasonLabels[sIdx].isNotEmpty
          ? seasonLabels[sIdx]
          : 'فصل ${sIdx + 1}';

      season.types.forEach((typeKey, groups) {
        for (final group in groups) {
          final String linkType;
          if (group.q == 'صوت') {
            linkType = 'audio';
          } else if (typeKey == 'dub') {
            linkType = 'dubbed';
          } else if (typeKey == 'sub') {
            linkType = 'subtitle';
          } else if (typeKey == 'none') {
            linkType = 'none';
          } else {
            linkType = typeKey;
          }

          final quality = '${group.q} ${group.spec}'.trim();

          for (final ep in group.eps) {
            final baseUrl = base[ep.server];
            if (baseUrl == null || baseUrl.isEmpty) continue;

            final rand12 = _random12Digits(rng);
            final url = '$baseUrl${ep.path}?v=$rand12';
            final episodeName = ep.label ??
                (ep.to > ep.from ? '${ep.from}-${ep.to}' : '${ep.from}');

            links.add(
              DownloadLink(
                type: linkType,
                quality: quality,
                url: url,
                kmLink: url,
                season: seasonLabel,
                seasonIndex: sIdx,
                episode: episodeName,
                episodeTo: ep.to > ep.from ? ep.to : null,
                label: ep.label,
                spec: group.spec.isNotEmpty ? group.spec : null,
                sizeMb: ep.sizeMb,
                minutes: ep.minutes,
              ),
            );
          }
        }
      });
    }

    return links;
  }

  static String _random12Digits(Random rng) {
    final buf = StringBuffer();
    buf.write(rng.nextInt(9) + 1); // first digit 1-9
    for (var i = 0; i < 11; i++) {
      buf.write(rng.nextInt(10));
    }
    return buf.toString();
  }
}
