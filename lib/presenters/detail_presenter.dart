import '../data/models/media/media_detail.dart';
import '../data/repositories/media_repository.dart';

class DetailPresenter {
  final MediaRepository repository;

  DetailPresenter(this.repository);

  Future<MediaDetail> getDetails(String url) async {
    return await repository.getMediaDetail(url);
  }

  Future<void> cacheClear() async {
    await repository.clearCache();
  }
}