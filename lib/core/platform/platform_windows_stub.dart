import 'platform_models.dart';

Future<List<ScannedPlayer>> scanWindowsVideoPlayers() async => const [];

Future<OpenVideoResult> openWindowsVideo(
  String urlOrPath, {
  String? playerId,
}) async =>
    OpenVideoResult.noPlayer;
