import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxo/core/theme/app_theme.dart';
import 'package:fluxo/core/services/cast_service.dart';
import 'package:fluxo/core/services/sniffer_service.dart';
import 'package:fluxo/core/services/stream_candidate.dart';
import 'package:fluxo/features/home/domain/entities/video_entity.dart';
import 'package:fluxo/features/home/domain/repositories/video_repository.dart';
import 'package:fluxo/features/home/presentation/bloc/home_cubit.dart';
import 'package:fluxo/features/home/presentation/bloc/home_state.dart';
import 'package:fluxo/features/home/presentation/pages/home_page.dart';

void main() {
  const channel = MethodChannel('com.fluxo.fluxo/cast');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('shows only a real Cast action in the top shell', (tester) async {
    final cubit = HomeCubit(repository: _UnusedRepository());

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomePage()),
      ),
    );
    await tester.pump();

    expect(find.text('Fluxo'), findsOneWidget);
    expect(find.byIcon(Icons.cast_rounded), findsOneWidget);
    expect(find.byIcon(Icons.public), findsNothing);
    expect(find.byIcon(Icons.share), findsNothing);

    await cubit.close();
  });

  testWidgets('pastes a URL and starts headless detection', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': 'https://example.test/live'};
      }
      return null;
    });
    final cubit = HomeCubit(
      repository: _UnusedRepository(),
      streamDetector: _Detector(),
      clientExtractor: (_) async => null,
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomePage()),
      ),
    );
    await tester.tap(find.text('Pegar enlace'));
    await tester.pumpAndSettle();

    expect(cubit.state, isA<HomeVideoLoaded>());
    expect(
        (cubit.state as HomeVideoLoaded).pageUrl, 'https://example.test/live');

    await cubit.close();
  });

  testWidgets('shows every source and casts only the selected one', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': 'https://example.test/live'};
      }
      return null;
    });
    final castService = _CastRecorder(
      state: const CastState(isConnected: true, deviceName: 'TV'),
    );
    final cubit = HomeCubit(
      repository: _UnusedRepository(),
      castService: castService,
      streamDetector: _Detector([
        _candidate('one.m3u8'),
        _candidate('two.m3u8'),
        _candidate('three.m3u8'),
      ]),
      clientExtractor: (_) async => null,
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomePage()),
      ),
    );
    await tester.tap(find.text('Pegar enlace'));
    await tester.pumpAndSettle();

    expect(find.text('3 señales encontradas'), findsOneWidget);
    expect(find.text('Señal 1'), findsOneWidget);
    expect(find.text('Señal 2'), findsOneWidget);
    expect(find.text('Señal 3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cast-source-1')));
    expect(castService.loadedUrls, ['https://media.test/two.m3u8']);

    await cubit.close();
  });

  testWidgets(
      'offers the browser only when headless detection needs interaction', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': 'https://example.test/requires-play'};
      }
      return null;
    });
    final cubit = HomeCubit(
      repository: _UnusedRepository(),
      streamDetector: _Detector(const []),
      clientExtractor: (_) async => null,
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomePage()),
      ),
    );
    expect(find.text('Abrir navegador'), findsNothing);
    await tester.tap(find.text('Pegar enlace'));
    await tester.pumpAndSettle();

    expect(find.text('Abrir navegador'), findsOneWidget);
    await cubit.close();
  });

  testWidgets('shows and executes only supported remote controls',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': 'https://example.test/video'};
      }
      return null;
    });
    final castService = _CastRecorder(
      state: const CastState(
        isConnected: true,
        deviceName: 'Sala de estar',
        playerState: CastPlayerState.playing,
        positionMs: 15000,
        durationMs: 60000,
        volume: 0.5,
      ),
    );
    final cubit = HomeCubit(
      repository: _UnusedRepository(),
      castService: castService,
      streamDetector: _Detector(),
      clientExtractor: (_) async => null,
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomePage()),
      ),
    );
    await tester.tap(find.text('Pegar enlace'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byKey(const ValueKey('cast-volume')), findsOneWidget);
    expect(find.byKey(const ValueKey('cast-seek')), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.drag(
      find.byKey(const ValueKey('cast-volume')),
      const Offset(40, 0),
    );
    await tester.drag(
      find.byKey(const ValueKey('cast-seek')),
      const Offset(40, 0),
    );

    expect(castService.pauseCalls, 1);
    expect(castService.volumeChanges, isNotEmpty);
    expect(castService.seekChanges, isNotEmpty);
    await cubit.close();
  });
}

class _UnusedRepository implements VideoRepository {
  @override
  Future<VideoEntity> extractVideo(String socialUrl) =>
      throw UnimplementedError();
}

StreamCandidate _candidate(String path) => StreamCandidate(
      url: 'https://media.test/$path',
      type: StreamType.hls,
    );

class _Detector implements StreamDetector {
  final List<StreamCandidate> candidates;

  _Detector([List<StreamCandidate>? candidates])
      : candidates = candidates ?? [_candidate('live.m3u8')];

  @override
  Future<List<StreamCandidate>> sniffVideos(
    String pageUrl, {
    Duration timeout = const Duration(seconds: 25),
    Duration quietPeriod = const Duration(seconds: 3),
    int maxCandidates = 12,
  }) async =>
      candidates;
}

class _CastRecorder extends CastService {
  final CastState state;
  final List<String> loadedUrls = [];
  final List<double> volumeChanges = [];
  final List<int> seekChanges = [];
  int pauseCalls = 0;

  _CastRecorder({this.state = const CastState()});

  @override
  CastState get currentState => state;

  @override
  Stream<CastState> get states => Stream.value(state);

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

  @override
  Future<bool> pause() async {
    pauseCalls++;
    return true;
  }

  @override
  Future<bool> seekTo(int positionMs) async {
    seekChanges.add(positionMs);
    return true;
  }

  @override
  Future<bool> setVolume(double volume) async {
    volumeChanges.add(volume);
    return true;
  }
}
