import 'movie_repository.dart';
import '../models/movie.dart';
import '../models/movie_detail.dart';

class MovieRepositoryImpl implements MovieRepository {
  // Mock Data for First Version
  final List<Movie> _mockMovies = [
    Movie(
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
      backdropUrl: 'https://intocdn.top/wp-content/uploads/2024/05/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg'
    ),
    Movie(
      title: 'House of the Dragon S02',
      posterUrl: 'https://picsum.photos/id/201/300/400',
      year: '2024',
      rating: '8.9',
      genres: ['Drama', 'Fantasy'],
      url: 'https://f2mx.top/series/hod',
    ),
    Movie(
      title: 'The Fall Guy',
      posterUrl: 'https://picsum.photos/id/237/300/400',
      year: '2024',
      rating: '7.3',
      genres: ['Action', 'Comedy'],
      url: '',
    ),
  ];

  @override
  Future<List<Movie>> getNewestMovies() async {
    await Future.delayed(const Duration(milliseconds: 800)); // simulate network
    return _mockMovies;
  }

  @override
  Future<List<Movie>> getPopularMovies() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return _mockMovies.reversed.toList();
  }

  @override
  Future<List<Movie>> searchMovies(String query) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _mockMovies
        .where((movie) => movie.title.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  @override
  Future<MovieDetail> getMovieDetail(String url) async {
    await Future.delayed(const Duration(milliseconds: 700));

    return MovieDetail(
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
        DownloadLink(type: 'subtitle', quality: '1080p', url: 'https://ymnyrfzzs84wqjrdxmmh85rn.abrtech.top/rD7g/Film/2024/Dune.Part.Two.2024.1080p.WEB-DL.YIFY.Farsi.Subbed.Film2Media.mkv', size: '2.8 GB'),
        DownloadLink(type: 'subtitle', quality: '720p', url: 'https://ymnyrfzzs84wqjrdxmmh85rn.abrtech.top/rD7g/Film/2024/Dune.Part.Two.2024.720p.WEB-DL.YIFY.Farsi.Subbed.Film2Media.mkv', size: '1.5 GB'),
      ],
    );
  }
}