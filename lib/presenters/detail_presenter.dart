import '../data/models/media/media.dart';
import '../data/models/media/media_detail.dart';
import '../data/repositories/media_repository.dart';

class DetailPresenter {
  final MediaRepository repository;

  DetailPresenter(this.repository);

  Future<MediaDetail> getDetails(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) async {
    return await repository.getMediaDetail(
      url,
      postId: postId,
      type: type,
      seedMedia: seedMedia,
    );
  }

  Future<List<Media>> getSimilarMedia(MediaDetail detail, {int limit = 10}) async {
    return await repository.getSimilarMedia(detail, limit: limit);
  }

  Future<void> cacheClear() async {
    await repository.clearCache();
  }
}
