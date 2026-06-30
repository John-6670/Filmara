import 'media_repository.dart';
import '../models/media/media.dart';
import '../models/media/media_detail.dart';
import '../models/home/home_data.dart';
import '../../core/services/scraper_service.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/home_scraper.dart';

class MediaRepositoryImpl implements MediaRepository {
  final ScraperService scraper;
  final CacheService cache;
  final HomeScraper parser;

  MediaRepositoryImpl({
    required this.scraper,
    required this.cache,
    required this.parser
  });

  @override
  Future<HomeData> getHome() async {
    String html;

    if (cache.isHomeCacheValid()) {
      html = cache.getCachedHome()!;
    } else {
      html = await scraper.fetchHtml(
        'https://www.f2mx.top',
      );

      await cache.cacheHome(html);
    }

    return HomeData(
      featured: parser.parseFeatured(html),
      sections: parser.parseSections(html),
    );
  }

  @override
  Future<List<Media>> searchMedia(String query) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final data = await getHome();
    return data.featured
        .where((movie) => movie.title.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  @override
  Future<MediaDetail> getMediaDetail(String url) async {
    await Future.delayed(const Duration(milliseconds: 700));

    return MediaDetail(
      title: 'Dune: Part Two',
      posterUrl: 'https://intocdn.top/wp-content/uploads/2024/05/1pdfLvkbY9ohJlCjQH2CZjjYVvJ-360x480.jpg',
      year: '1402',
      rating: '8.5',
      genres: ['Sci-Fi', 'Adventure', 'Action', 'Drama'],
      url: 'https://www.f2mx.top/14206/dune-part-two-2023/',
      time: 166,
      country: 'United States',
      doubled: true,
      subtitle: true,
      backdropUrl: 'https://intocdn.top/wp-content/uploads/2024/05/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg',
      synopsis: 'تلماسه 2 یا تلماسه بخش دو؛ فیلمی در سبک حماسی علمی تخیلی در ادامه فیلم تلماسه 2021 به کارگردانی دنی ویلنوو، دومین اقتباس برنامه‌ریزی‌شده بر پایهٔ نیمهٔ دومِ کتابِ نخست از رمانی به همین نام از سال ۱۹۶۵ اثر فرانک هربرت با نقش آفرینی تیموتی شالامی، فلورنس پیو، زندایا، ربکا فرگوسن، جاش برولین، استلان اسکاشگورد، دیو باتیستا، شارلوت رمپلینگ، خاویر باردم، کریستوفر واکن و لئا سیدو است. فیلم دوم به بررسیِ سفر اسطوره‌ایِ دوک پل اتریدیز می‌پردازد که با قدرت‌های روشن‌بینی خود می‌تواند بشریت را به آینده‌ای بهتر راهنمایی کند. پل در حال حاضر با چانی و فرمن متحد شده‌است و در مسیر جنگ انتقام از توطئه‌گرانی قرار می‌گیرد که خانوادهٔ او را نابود کرده‌اند. پس از به دست‌گرفتن کنترل امپراتوری و مواجهه‌شدن با یک انتخاب بین عشق زندگی‌اش و سرنوشتِ تمام جهان، او تلاش می‌کند تا از آینده‌ای وحشتناک جلوگیری کند، که فقط خودش می‌تواند آن را پیش‌بینی کند…',
      cast: ['Timothée Chalamet', 'Zendaya', 'Rebecca Ferguson'],
      comments: ['Best movie ever!', 'Visuals are insane'],
      downloadLinks: [
        DownloadLink(type: 'subtitle', quality: '1080p', url: 'https://ymnyrfzzs84wqjrdxmmh85rn.abrtech.top/rD7g/Film/2024/Dune.Part.Two.2024.1080p.WEB-DL.YIFY.Farsi.Subbed.Film2Media.mkv'),
        DownloadLink(type: 'subtitle', quality: '720p', url: 'https://ymnyrfzzs84wqjrdxmmh85rn.abrtech.top/rD7g/Film/2024/Dune.Part.Two.2024.720p.WEB-DL.YIFY.Farsi.Subbed.Film2Media.mkv'),
      ]
    );
  }
}