import '../models/movie.dart';
import '../models/movie_detail.dart';

abstract class MovieRepository {
  Future<List<Movie>> getNewestMovies();
  Future<List<Movie>> getPopularMovies();
  Future<List<Movie>> searchMovies(String query);
  Future<MovieDetail> getMovieDetail(String url);
}