import 'package:flutter_test/flutter_test.dart';
import 'package:fluxo/core/services/stream_candidate.dart';

void main() {
  group('StreamCandidate.fromUrl', () {
    test('classifies HLS, DASH, and direct video sources', () {
      expect(
        StreamCandidate.fromUrl('https://media.test/live/master.m3u8')?.type,
        StreamType.hls,
      );
      expect(
        StreamCandidate.fromUrl('https://media.test/live/manifest.mpd')?.type,
        StreamType.dash,
      );
      expect(
        StreamCandidate.fromUrl('https://media.test/video.mp4')?.type,
        StreamType.mp4,
      );
    });

    test('normalizes extension matching without changing the source URL', () {
      const url = 'https://media.test/LIVE.M3U8?token=abc';
      final candidate = StreamCandidate.fromUrl(url);

      expect(candidate?.url, url);
      expect(candidate?.type, StreamType.hls);
    });

    test('keeps supported direct-video CDN URLs without file extensions', () {
      expect(
        StreamCandidate.fromUrl(
          'https://rr1---sn.test.googlevideo.com/videoplayback?id=live',
        )?.type,
        StreamType.mp4,
      );
      expect(
        StreamCandidate.fromUrl('https://video.xx.fbcdn.net/video?id=live')
            ?.type,
        StreamType.mp4,
      );
    });

    test('rejects segments, assets, blob URLs, and analytics traffic', () {
      final rejected = [
        'blob:https://media.test/id',
        'https://media.test/chunk.ts',
        'https://media.test/video.mp4?range=0-100',
        'https://media.test/player.js',
        'https://google-analytics.com/collect/video.mp4',
      ];

      for (final url in rejected) {
        expect(StreamCandidate.fromUrl(url), isNull, reason: url);
      }
    });
  });

  group('StreamCandidateSet', () {
    test('deduplicates URLs while preserving discovery order', () {
      final candidates = StreamCandidateSet();

      candidates.addUrl('https://media.test/primary.m3u8');
      candidates.addUrl('https://media.test/backup.m3u8');
      candidates.addUrl('https://media.test/primary.m3u8');
      candidates.addUrl('  https://media.test/primary.m3u8  ');

      expect(
        candidates.values.map((candidate) => candidate.url),
        [
          'https://media.test/primary.m3u8',
          'https://media.test/backup.m3u8',
        ],
      );
    });

    test('limits the number of collected sources', () {
      final candidates = StreamCandidateSet(maxCandidates: 2);

      expect(candidates.addUrl('https://media.test/one.m3u8'), isTrue);
      expect(candidates.addUrl('https://media.test/two.m3u8'), isTrue);
      expect(candidates.addUrl('https://media.test/three.m3u8'), isFalse);
      expect(candidates.values, hasLength(2));
    });
  });
}
