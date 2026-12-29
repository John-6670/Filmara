import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';
import 'update_installer_stub.dart'
    if (dart.library.io) 'update_installer_io.dart' as installer;

class ReleaseAsset {
  final String name;
  final String downloadUrl;
  final int size;
  final String? digest;

  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    this.size = 0,
    this.digest,
  });

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) => ReleaseAsset(
        name: json['name']?.toString() ?? '',
        downloadUrl: json['browser_download_url']?.toString() ?? '',
        size: (json['size'] as num?)?.toInt() ?? 0,
        digest: json['digest']?.toString(),
      );
}

class ReleaseInfo {
  final String tagName;
  final String version;
  final String name;
  final String body;
  final String htmlUrl;
  final bool draft;
  final bool prerelease;
  final List<ReleaseAsset> assets;

  const ReleaseInfo({
    required this.tagName,
    required this.version,
    required this.name,
    required this.body,
    required this.htmlUrl,
    this.draft = false,
    this.prerelease = false,
    this.assets = const [],
  });

  factory ReleaseInfo.fromJson(Map<String, dynamic> json) {
    final tag = json['tag_name']?.toString() ?? '';
    final cleanVer = tag.replaceFirst(RegExp(r'^[vV]'), '').trim();
    final rawAssets = json['assets'];
    final assets = rawAssets is List
        ? rawAssets
            .whereType<Map>()
            .map((e) => ReleaseAsset.fromJson(Map<String, dynamic>.from(e)))
            .where((a) => a.downloadUrl.isNotEmpty)
            .toList(growable: false)
        : const <ReleaseAsset>[];
    return ReleaseInfo(
      tagName: tag,
      version: cleanVer,
      name: json['name']?.toString() ?? tag,
      body: json['body']?.toString() ?? '',
      htmlUrl: json['html_url']?.toString() ?? '',
      draft: json['draft'] == true,
      prerelease: json['prerelease'] == true,
      assets: assets,
    );
  }
}

/// Compares two semver strings (`v3.1.0+5` vs `3.0.0+4`).
/// Returns positive if [a] > [b], negative if [a] < [b], 0 if equal.
int compareSemver(String a, String b) {
  List<int> parse(String v) {
    final stripped = v.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final buildSplit = stripped.split('+');
    final nums = buildSplit[0]
        .split('-')[0]
        .split('.')
        .map((p) => int.tryParse(p) ?? 0)
        .toList();
    while (nums.length < 3) {
      nums.add(0);
    }
    final build = buildSplit.length > 1 ? (int.tryParse(buildSplit[1]) ?? 0) : 0;
    return [nums[0], nums[1], nums[2], build];
  }

  final pa = parse(a);
  final pb = parse(b);
  for (var i = 0; i < 4; i++) {
    final cmp = pa[i].compareTo(pb[i]);
    if (cmp != 0) return cmp;
  }
  return 0;
}

ReleaseAsset? selectReleaseAsset(
  List<ReleaseAsset> assets, {
  required TargetPlatform platform,
  required bool isWeb,
  List<String> abis = const [],
}) {
  if (isWeb || assets.isEmpty) return null;
  if (platform == TargetPlatform.android) {
    final isArm64 = abis.any((a) => a.toLowerCase().contains('arm64'));
    if (isArm64) {
      final armAsset = assets
          .where((a) => a.name.toLowerCase().contains('armv8a'))
          .firstOrNull;
      if (armAsset != null) return armAsset;
    }
    return assets
        .where((a) => a.name.toLowerCase().contains('universal'))
        .firstOrNull;
  }
  if (platform == TargetPlatform.windows) {
    final setup = assets
        .where((a) => a.name.toLowerCase().endsWith('setup.exe'))
        .firstOrNull;
    if (setup != null) return setup;
    return assets
        .where((a) => a.name.toLowerCase().endsWith('portable.zip'))
        .firstOrNull;
  }
  return null;
}

class UpdateService {
  static const Duration checkThrottle = Duration(hours: 6);
  final Dio _dio;

  UpdateService({Dio? dio}) : _dio = dio ?? Dio();

  Future<ReleaseInfo?> fetchLatestRelease() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://api.github.com/repos/${AppConstants.githubRepo}/releases/latest',
        options: Options(
          headers: const {'Accept': 'application/vnd.github+json'},
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 10),
        ),
      );
      final data = res.data;
      if (data == null) return null;
      final info = ReleaseInfo.fromJson(data);
      if (info.draft || info.prerelease || info.version.isEmpty) {
        return null;
      }
      return info;
    } catch (e) {
      debugPrint('UpdateService.fetchLatestRelease failed: $e');
      return null;
    }
  }

  static Future<bool> verifyDigest(String path, String? digest) {
    if (digest == null || digest.trim().isEmpty) return Future.value(true);
    return installer.verifyFileSha256Impl(path, digest);
  }

  static Future<String> install(
    String path, {
    required String htmlUrl,
  }) async {
    final res = await installer.installUpdateImpl(path, htmlUrl: htmlUrl);
    if (res == 'openUrl' && htmlUrl.isNotEmpty) {
      final uri = Uri.tryParse(htmlUrl);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return 'opened';
    }
    return res;
  }

  static Future<void> openReleasePage(String htmlUrl) async {
    final uri = Uri.tryParse(htmlUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
