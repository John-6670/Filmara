import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/network/f2m_client.dart';
import '../core/services/cache_service.dart';
import '../core/services/f2m_api_service.dart';

import '../data/repositories/media_repository.dart';
import '../data/repositories/media_repository_impl.dart';

import '../presenters/home_presenter.dart';
import '../presenters/detail_presenter.dart';
import '../presenters/search_presenter.dart';

import '../providers/home_provider.dart';
import '../providers/detail_provider.dart';
import '../providers/search_provider.dart';


final List<SingleChildWidget> appProviders = [
  // Services
  Provider<CacheService>(
    create: (_) => CacheService(),
  ),

  Provider<F2mClient>(
    create: (_) => F2mClient(),
  ),

  Provider<F2mApiService>(
    create: (context) => F2mApiService(
      context.read<F2mClient>(),
    ),
  ),

  // Repositories
  Provider<MediaRepository>(
    create: (context) => MediaRepositoryImpl(
      api: context.read<F2mApiService>(),
      cache: context.read<CacheService>(),
    ),
  ),

  // Presenters
  Provider<HomePresenter>(
    create: (context) => HomePresenter(
      context.read<MediaRepository>(),
    ),
  ),

  Provider<DetailPresenter>(
    create: (context) => DetailPresenter(
      context.read<MediaRepository>()
    ),
  ),

  Provider<SearchPresenter>(
    create: (context) => SearchPresenter(
        context.read<MediaRepository>()
    ),
  ),

  // Providers
  ChangeNotifierProvider<HomeProvider>(
    create: (context) => HomeProvider(
      context.read<HomePresenter>(),
      context.read<CacheService>()
    ),
  ),

  ChangeNotifierProvider<DetailProvider>(
    create: (context) => DetailProvider(
      context.read<DetailPresenter>()
    ),
  ),

  ChangeNotifierProvider<SearchProvider>(
      create: (context) => SearchProvider(
        context.read<SearchPresenter>()
      )
  )
];