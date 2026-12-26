import '../data/models/media/cast.dart';
import '../data/models/media/media.dart';
import '../data/repositories/media_repository.dart';

class SearchPresenter {
  final MediaRepository repository;

  SearchPresenter(this.repository);

  Future<List<Media>> search(String query) async {
    return await repository.searchMedia(query);
  }

  Future<({List<Media> media, List<Cast> people})> searchAll(
    String query,
  ) async {
    return await repository.searchAll(query);
  }
}
