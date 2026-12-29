import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/network/f2m_client.dart';
import '../core/services/app_settings_service.dart';
import '../core/services/cache_service.dart';
import '../core/services/download_manager_service.dart';
import '../core/services/f2m_api_service.dart';
import '../core/services/player_scan_service.dart';
import '../core/services/series_update_service.dart';
import '../core/services/update_service.dart';
import '../core/services/user_activity_service.dart';

import '../data/repositories/media_repository.dart';
import '../data/repositories/media_repository_impl.dart';

import '../presenters/detail_presenter.dart';
import '../presenters/home_presenter.dart';
import '../presenters/search_presenter.dart';

import 'app_settings_provider.dart';
import 'browse_provider.dart';
import 'detail_provider.dart';
import 'device_profile_provider.dart';
import 'download_provider.dart';
import 'home_provider.dart';
import 'person_provider.dart';
import 'player_scan_provider.dart';
import 'search_provider.dart';
import 'update_provider.dart';
import 'user_activity_provider.dart';

final List<SingleChildWidget> appProviders = [
  // Services
  Provider<CacheService>(
    create: (_) => CacheService(),
  ),

  Provider<AppSettingsService>(
    create: (_) => AppSettingsService(),
  ),

  Provider<PlayerScanService>(
    create: (context) => PlayerScanService(
      context.read<AppSettingsService>(),
    ),
  ),

  Provider<UpdateService>(
    create: (_) => UpdateService(),
  ),

  Provider<DownloadManagerService>(
    create: (_) => DownloadManagerService(),
  ),

  Provider<F2mClient>(
    create: (_) => F2mClient(),
  ),

  Provider<F2mApiService>(
    create: (context) => F2mApiService(
      context.read<F2mClient>(),
    ),
  ),

  Provider<UserActivityService>(
    create: (context) => UserActivityService(
      cache: context.read<CacheService>(),
    ),
  ),

  // Repositories
  Provider<MediaRepository>(
    create: (context) => MediaRepositoryImpl(
      api: context.read<F2mApiService>(),
      cache: context.read<CacheService>(),
    ),
  ),

  Provider<SeriesUpdateService>(
    create: (context) => SeriesUpdateService(
      repository: context.read<MediaRepository>(),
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
      context.read<MediaRepository>(),
    ),
  ),

  Provider<SearchPresenter>(
    create: (context) => SearchPresenter(
      context.read<MediaRepository>(),
    ),
  ),

  // Providers
  ChangeNotifierProvider<DeviceProfileProvider>(
    create: (_) => DeviceProfileProvider(),
  ),

  ChangeNotifierProvider<AppSettingsProvider>(
    create: (context) => AppSettingsProvider(
      context.read<AppSettingsService>(),
    ),
  ),

  ChangeNotifierProvider<PlayerScanProvider>(
    create: (context) => PlayerScanProvider(
      context.read<PlayerScanService>(),
      context.read<AppSettingsProvider>(),
    ),
  ),

  ChangeNotifierProvider<DownloadProvider>(
    create: (context) => DownloadProvider(
      context.read<DownloadManagerService>(),
    ),
  ),

  ChangeNotifierProvider<UpdateProvider>(
    create: (context) => UpdateProvider(
      context.read<UpdateService>(),
      context.read<AppSettingsProvider>(),
      context.read<DownloadProvider>(),
      context.read<DeviceProfileProvider>(),
    ),
  ),

  ChangeNotifierProvider<HomeProvider>(
    create: (context) => HomeProvider(
      context.read<HomePresenter>(),
      context.read<CacheService>(),
    ),
  ),

  ChangeNotifierProvider<DetailProvider>(
    create: (context) => DetailProvider(
      context.read<DetailPresenter>(),
      userActivityService: context.read<UserActivityService>(),
    ),
  ),

  ChangeNotifierProvider<SearchProvider>(
    create: (context) => SearchProvider(
      context.read<SearchPresenter>(),
    ),
  ),

  ChangeNotifierProvider<BrowseProvider>(
    create: (context) => BrowseProvider(
      context.read<MediaRepository>(),
    ),
  ),

  ChangeNotifierProvider<UserActivityProvider>(
    create: (context) => UserActivityProvider(
      context.read<UserActivityService>(),
      seriesUpdateService: context.read<SeriesUpdateService>(),
      mediaRepository: context.read<MediaRepository>(),
    ),
  ),

  ChangeNotifierProvider<PersonProvider>(
    create: (context) => PersonProvider(
      context.read<MediaRepository>(),
    ),
  ),
];
