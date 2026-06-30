import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/services/cache_service.dart';
import '../core/services/scraper_service.dart';
import '../core/services/home_scraper.dart';

import '../data/repositories/media_repository.dart';
import '../data/repositories/media_repository_impl.dart';

import '../presenters/home_presenter.dart';
import '../providers/home_provider.dart';

final List<SingleChildWidget> appProviders = [
  // Services
  Provider<CacheService>(
    create: (_) => CacheService(),
  ),

  Provider<ScraperService>(
    create: (_) => ScraperService(),
  ),

  Provider<HomeScraper>(
    create: (_) => HomeScraper(),
  ),

  // Repositories
  Provider<MediaRepository>(
    create: (context) => MediaRepositoryImpl(
      scraper: context.read<ScraperService>(),
      cache: context.read<CacheService>(),
      parser: context.read<HomeScraper>(),
    ),
  ),

  // Presenters
  Provider<HomePresenter>(
    create: (context) => HomePresenter(
      context.read<MediaRepository>(),
    ),
  ),

  // Providers
  ChangeNotifierProvider<HomeProvider>(
    create: (context) => HomeProvider(
      context.read<HomePresenter>(),
    ),
  ),
];