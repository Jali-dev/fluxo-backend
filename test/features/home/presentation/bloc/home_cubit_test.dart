import 'package:flutter_test/flutter_test.dart';
import 'package:fluxo/core/services/cast_service.dart';
import 'package:fluxo/core/services/sniffer_service.dart';
import 'package:fluxo/core/services/stream_candidate.dart';
import 'package:fluxo/features/home/domain/entities/video_entity.dart';
import 'package:fluxo/features/home/domain/repositories/video_repository.dart';
import 'package:fluxo/features/home/presentation/bloc/home_cubit.dart';
import 'package:fluxo/features/home/presentation/bloc/home_state.dart';

void main() {
  test('collects every unique source without casting automatically', () async {
    final castService = _FakeCastService();
    final cubit = HomeCubit(
      repository: _FakeRepository(
        result: const VideoEntity(
          title: 'Primary',
          thumbnail: '',
          directUrl: 'https://media.test/primary.mp4',
          type: 'recorded',
        ),
      ),
      castService: castService,
      streamDetector: _FakeStreamDetector([
        _candidate('primary.mp4', StreamType.mp4),
        _candidate('live-one.m3u8', StreamType.hls),
        _candidate('live-two.mpd', StreamType.dash),
      ]),
      clientExtractor: (_) async => 'https://media.test/live-one.m3u8',
    );

    await cubit.onLinkReceived('Watch https://example.test/page now');

    final state = cubit.state as HomeVideoLoaded;
    expect(state.videos.map((video) => video.directUrl), [
      'https://media.test/primary.mp4',
      'https://media.test/live-one.m3u8',
      'https://media.test/live-two.mpd',
    ]);
    expect(castService.loadedUrls, isEmpty);
    await cubit.close();
  });

  test('casts only the source explicitly selected by the user', () async {
    final castService = _FakeCastService();
    final cubit = HomeCubit(
      repository: _FakeRepository(error: Exception('API unavailable')),
      castService: castService,
      streamDetector: _FakeStreamDetector([
        _candidate('one.m3u8', StreamType.hls),
        _candidate('two.m3u8', StreamType.hls),
      ]),
      clientExtractor: (_) async => null,
    );

    await cubit.onLinkReceived('https://example.test/page');
    final selected = (cubit.state as HomeVideoLoaded).videos.last;
    await cubit.loadVideoToCast(selected);

    expect(castService.loadedUrls, ['https://media.test/two.m3u8']);
    await cubit.close();
  });

  test('reports invalid shared text instead of starting detection', () async {
    final detector = _FakeStreamDetector(const []);
    final cubit = HomeCubit(
      repository: _FakeRepository(error: Exception('should not run')),
      streamDetector: detector,
      clientExtractor: (_) async => null,
    );

    await cubit.onLinkReceived('This text does not contain a link');

    expect(cubit.state, isA<HomeError>());
    expect(detector.calls, 0);
    await cubit.close();
  });

  test('offers browser fallback only after valid headless detection is empty',
      () async {
    final cubit = HomeCubit(
      repository: _FakeRepository(error: Exception('API unavailable')),
      streamDetector: _FakeStreamDetector(const []),
      clientExtractor: (_) async => null,
    );

    await cubit.onLinkReceived('https://example.test/requires-play');

    final error = cubit.state as HomeError;
    expect(error.requiresInteraction, isTrue);
    expect(error.pageUrl, 'https://example.test/requires-play');

    cubit.acceptBrowserResults(const [
      VideoEntity(
        title: 'Browser signal',
        thumbnail: '',
        directUrl: 'https://media.test/browser.m3u8',
        type: 'live',
      ),
    ]);

    expect((cubit.state as HomeVideoLoaded).videos, hasLength(1));
    await cubit.close();
  });
}

StreamCandidate _candidate(String path, StreamType type) =>
    StreamCandidate(url: 'https://media.test/$path', type: type);

class _FakeRepository implements VideoRepository {
  final VideoEntity? result;
  final Object? error;

  _FakeRepository({this.result, this.error});

  @override
  Future<VideoEntity> extractVideo(String socialUrl) async {
    if (error != null) throw error!;
    return result!;
  }
}

class _FakeStreamDetector implements StreamDetector {
  final List<StreamCandidate> result;
  int calls = 0;

  _FakeStreamDetector(this.result);

  @override
  Future<List<StreamCandidate>> sniffVideos(
    String pageUrl, {
    Duration timeout = const Duration(seconds: 25),
    Duration quietPeriod = const Duration(seconds: 3),
    int maxCandidates = 12,
  }) async {
    calls++;
    return result;
  }
}

class _FakeCastService extends CastService {
  final List<String> loadedUrls = [];

  @override
  Future<bool> loadMedia({
    required String url,
    String? title,
    String? subtitle,
    String? imageUrl,
    String? contentType = 'video/mp4',
    bool isLive = false,
  }) async {
    loadedUrls.add(url);
    return true;
  }
}
