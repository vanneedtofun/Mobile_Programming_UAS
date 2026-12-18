import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import '../model/game_model.dart';

class ApiService {
  static const String baseUrl = 'https://www.freetogame.com/api';
  static const Duration _timeout = Duration(seconds: 15);

  static Future<List<GameModel>> fetchGames({
    String? platform,
    String? category,
    String? sortBy,
    int? limit,
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    final shouldClose = client == null;

    try {
      final queryParams = <String, String>{};
      if (platform != null && platform.isNotEmpty && platform != 'all') {
        queryParams['platform'] = platform;
      }
      if (category != null && category.isNotEmpty && category != 'all') {
        queryParams['category'] = category;
      }
      if (sortBy != null && sortBy.isNotEmpty) {
        queryParams['sort-by'] = sortBy;
      }

      final uri = Uri.parse('$baseUrl/games').replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final response = await httpClient.get(uri).timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);
        if (decoded is! List) {
          return [];
        }
        final iterable = limit != null ? decoded.take(limit) : decoded;
        return iterable
            .whereType<Map<String, dynamic>>()
            .map(GameModel.fromJson)
            .toList();
      } else if (response.statusCode == 404) {
        return [];
      } else {
        throw Exception('Gagal memuat daftar game (Status: ${response.statusCode})');
      }
    } on TimeoutException {
      throw Exception('Waktu koneksi habis. Periksa jaringan internet Anda.');
    } on SocketException {
      throw Exception('Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Terjadi kesalahan tak terduga: $e');
    } finally {
      if (shouldClose) {
        httpClient.close();
      }
    }
  }

  static const Map<String, String> _genreSlugMap = {
    'shooter': 'shooter',
    'battle royale': 'battle-royale',
    'strategy': 'strategy',
    'mmorpg': 'mmorpg',
    'action rpg': 'action-rpg',
    'fighting': 'fighting',
    'card': 'card',
    'card game': 'card',
    'social': 'social',
    'sports': 'sports',
    'mmo': 'mmo',
    'moba': 'moba',
    'action': 'action',
    'action game': 'action',
    'racing': 'racing',
    'fantasy': 'fantasy',
    'arpg': 'action-rpg',
    'mmoarpg': 'mmorpg',
  };

  static String? categorySlugForGenre(String genre) {
    return _genreSlugMap[genre.trim().toLowerCase()];
  }

  static Future<List<GameModel>> fetchGamesByGenre(
    String genre, {
    String? platform,
    String? sortBy,
    http.Client? client,
  }) async {
    final normalized = genre.trim().toLowerCase();
    final slug = categorySlugForGenre(genre);
    final exactSlugMatch = slug != null &&
        (normalized == slug.replaceAll('-', ' ') || normalized == slug);

    if (exactSlugMatch) {
      final results = await fetchGames(
        platform: platform,
        category: slug,
        sortBy: sortBy,
        client: client,
      );
      if (results.isNotEmpty) return results;
    }

    final allGames = await fetchGames(
      platform: platform,
      sortBy: sortBy,
      client: client,
    );
    return allGames
        .where((g) => g.genre.trim().toLowerCase() == normalized)
        .toList();
  }

  static Future<GameDetailModel> fetchGameDetail(
    int id, {
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    final shouldClose = client == null;

    try {
      final uri = Uri.parse('$baseUrl/game').replace(
        queryParameters: {'id': '$id'},
      );
      final response = await httpClient.get(uri).timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          return GameDetailModel.fromJson(decoded);
        }
        throw Exception('Format data detail game tidak valid.');
      } else {
        throw Exception('Gagal memuat detail game (Status: ${response.statusCode})');
      }
    } on TimeoutException {
      throw Exception('Waktu koneksi habis saat memuat detail game.');
    } on SocketException {
      throw Exception('Tidak ada koneksi internet.');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Terjadi kesalahan saat memuat detail: $e');
    } finally {
      if (shouldClose) {
        httpClient.close();
      }
    }
  }
}
