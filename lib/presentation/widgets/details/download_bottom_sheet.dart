import 'package:flutter/material.dart';

import '../../../../data/models/movie_detail.dart';

class DownloadBottomSheet extends StatelessWidget {
  final MovieDetail detail;

  const DownloadBottomSheet({super.key, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('دانلود فیلم', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          const Text('کیفیت', style: TextStyle(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 10),
          ...detail.downloadLinks.map((link) => ListTile(
            title: Text('${link.quality} - ${link.size}'),
            subtitle: Text(link.type == 'subtitle' ? 'با زیرنویس' : 'دوبله'),
            trailing: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('در حال دانلود ${link.quality}...')),
                );
              },
              child: const Text('دانلود'),
            ),
          )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}