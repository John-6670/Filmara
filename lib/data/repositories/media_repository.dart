import '../models/media.dart';
import '../models/media_detail.dart';

abstract class MediaRepository {
  Future<List<Media>> getNewestMedia();

  Future<List<Media>> getPopularMedia();

  Future<List<Media>> searchMedia(String query);

  Future<MediaDetail> getMediaDetail(String url);
}