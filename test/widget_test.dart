import 'package:filmara/data/models/media/download_link.dart';
import 'package:filmara/presentation/widgets/details/download_link_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('DownloadLinkTile shows episode, quality, and formatted size', (tester) async {
    const link = DownloadLink(
      type: 'dubbed',
      quality: '1080p BluRay x264',
      spec: 'BluRay x264',
      url: 'https://example.com/ep1.mkv?v=123456789012',
      episode: '1',
      sizeMb: 1536,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DownloadLinkTile(
            link: link,
            icon: Icons.download_rounded,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('قسمت 1'), findsOneWidget);
    expect(find.text('1080p BluRay x264 • 1.5 GB'), findsOneWidget);
    expect(find.byIcon(Icons.mic), findsOneWidget);
  });
}
