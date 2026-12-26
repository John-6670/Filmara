import '../models/home/home_data.dart';
import '../models/media/cast.dart';
import '../models/media/media.dart';
import '../models/media/media_detail.dart';
import '../models/media/person_detail.dart';

abstract class MediaRepository {
  Future<HomeData> getHome();
  Future<HomeData> getHomeNew();

  Future<MediaDetail> getMediaDetail(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  });

  Future<PersonDetail> getPersonDetail(String url);

  Future<List<Media>> searchMedia(String query);

  Future<({List<Media> media, List<Cast> people})> searchAll(String query);

  Future<void> clearCache();
}
