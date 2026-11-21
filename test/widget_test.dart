import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/network/jwt_utils.dart';
import 'package:soundify/core/utils/formatters.dart';
import 'package:soundify/core/utils/validators.dart';
import 'package:soundify/models/paginated.dart';
import 'package:soundify/models/playlist.dart';
import 'package:soundify/models/track.dart';
import 'package:soundify/models/user.dart';

String _makeJwt(int expSeconds) {
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})));
  final payload = base64Url.encode(utf8.encode(jsonEncode({'exp': expSeconds})));
  return '$header.$payload.sig';
}

void main() {
  group('Validators', () {
    test('validates email format', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid-email'), isNotNull);
      expect(Validators.email('student@example.com'), isNull);
    });

    test('validates password rules', () {
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('onlyletters'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('StrongPass123'), isNull);
    });

    test('validates otp with latin and persian digits', () {
      expect(Validators.otp('12345'), isNotNull);
      expect(Validators.otp('123456'), isNull);
      expect(Validators.otp('۱۲۳۴۵۶'), isNull);
    });
  });

  group('Formatters', () {
    test('formats durations with Persian digits', () {
      expect(formatSeconds(279), '۴:۳۹');
      expect(formatSeconds(65), '۱:۰۵');
      expect(normalizeDigits('۱۲۳۴۵۶'), '123456');
    });
  });

  group('Models', () {
    test('parses track and converts to/from MediaItem', () {
      final track = Track.fromJson({
        'id': 'T-123',
        'title': 'Paradise',
        'artist': 'Coldplay',
        'album': 'Mylo Xyloto',
        'cover_url': 'https://example.com/cover.jpg',
        'duration': 279,
        'stream_url': 'https://soundify.easyfound.ir/api/v1/tracks/T-123/stream/',
        'is_favorite': true,
      });

      expect(track.id, 'T-123');
      expect(track.isFavorite, true);

      final roundTrip = Track.fromMediaItem(track.toMediaItem());
      expect(roundTrip.id, track.id);
      expect(roundTrip.title, track.title);
      expect(roundTrip.artist, track.artist);
      expect(roundTrip.streamUrl, track.streamUrl);
      expect(roundTrip.duration, track.duration);
    });

    test('parses paginated playlists and user', () {
      final paginated = Paginated.fromJson(
        {
          'count': 1,
          'next': null,
          'previous': null,
          'results': [
            {
              'id': 7,
              'name': 'Road Trip',
              'description': 'Favorites',
              'is_public': true,
              'track_count': 2,
              'tracks': [
                {'id': 'b', 'title': 'Second', 'artist': 'A', 'duration': 100, 'position': 1},
                {'id': 'a', 'title': 'First', 'artist': 'A', 'duration': 90, 'position': 0},
              ],
            }
          ],
        },
        Playlist.fromJson,
      );

      expect(paginated.count, 1);
      expect(paginated.results.first.tracks.first.id, 'a');

      final user = User.fromJson({
        'id': 1,
        'username': 'student01',
        'email': 'student@example.com',
        'display_name': 'Ali',
        'is_verified': true,
      });
      expect(user.displayLabel, 'Ali');
      expect(user.isVerified, true);
    });
  });

  group('JwtUtils', () {
    test('detects expiring token', () {
      final past = DateTime.now().toUtc().subtract(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000;
      final future = DateTime.now().toUtc().add(const Duration(minutes: 15)).millisecondsSinceEpoch ~/ 1000;

      expect(JwtUtils.isExpiringSoon(_makeJwt(past)), true);
      expect(JwtUtils.isExpiringSoon(_makeJwt(future)), false);
    });
  });
}
