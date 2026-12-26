import '../data/models/home/home_data.dart';
import '../data/models/media/media.dart';
import '../data/models/user/user_activity.dart';
import '../data/repositories/media_repository.dart';

class HomePresenter {
  final MediaRepository repository;

  HomePresenter(this.repository);

  Future<HomeData> loadHome() async {
    return await repository.getHome();
  }

  Future<HomeData> loadHomeNew() async {
    return await repository.getHomeNew();
  }

  Future<List<Media>> loadRecommendations(
    List<WatchedItem> watched,
    List<WatchlistItem> favorites,
  ) async {
    return await repository.getRecommendedForUser(watched, favorites);
  }
}
