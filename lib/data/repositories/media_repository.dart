import '../models/media/media.dart';
import '../models/media/media_detail.dart';
import '../models/home/home_data.dart';

abstract class MediaRepository {
  Future<HomeData> getHome();
  Future<HomeData> getHomeNew();

  Future<MediaDetail> getMediaDetail(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  });

  Future<List<Media>> searchMedia(String query);

  Future<void> clearCache();
}
