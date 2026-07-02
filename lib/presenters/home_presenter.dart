import '../data/models/home/home_data.dart';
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
}