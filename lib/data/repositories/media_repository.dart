import '../models/home/home_data.dart';
import '../models/media/cast.dart';
import '../models/media/media.dart';
import '../models/media/media_detail.dart';
import '../models/media/person_detail.dart';
import '../models/user/user_activity.dart';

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

  Future<({List<Media> media, List<Cast> people})> searchAll(
    String query, {
    String? type,
    String? sort,
    String? genre,
    String? country,
    bool? dubbed,
    String? minYear,
    String? maxYear,
  });

  Future<List<Media>> browseMedia({
    String? type,
    String? sort,
    bool? dubbed,
    String? genre,
    String? minYear,
    String? maxYear,
    int limit = 60,
  });

  Future<List<Media>> getSimilarMedia(
    MediaDetail detail, {
    int limit = 10,
  });

  Future<List<Media>> getRecommendedForUser(
    List<WatchedItem> watched,
    List<WatchlistItem> favorites, {
    int limit = 15,
  });

  Future<void> clearCache();
}
