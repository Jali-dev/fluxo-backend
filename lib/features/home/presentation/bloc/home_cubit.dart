import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluxo/core/services/cast_service.dart';
import 'package:fluxo/core/services/facebook_client_extractor.dart';
import 'package:fluxo/core/services/sniffer_service.dart';
import 'package:fluxo/core/services/stream_candidate.dart';
import 'package:fluxo/features/home/domain/entities/video_entity.dart';
import 'package:fluxo/features/home/domain/repositories/video_repository.dart';

import 'home_state.dart';

typedef ClientVideoExtractor = Future<String?> Function(String pageUrl);

class HomeCubit extends Cubit<HomeState> {
  final VideoRepository repository;
  final CastService _castService;
  final StreamDetector _streamDetector;
  final ClientVideoExtractor _clientExtractor;

  HomeCubit({
    required this.repository,
    CastService? castService,
    StreamDetector? streamDetector,
    ClientVideoExtractor? clientExtractor,
  })  : _castService = castService ?? CastService(),
        _streamDetector = streamDetector ?? SnifferService(),
        _clientExtractor =
            clientExtractor ?? FacebookClientExtractor().extractVideoUrl,
        super(HomeInitial());

  String? _lastLink;
  String? get currentLink => _lastLink;
  CastState get castState => _castService.currentState;
  Stream<CastState> get castStates => _castService.states;

  Future<void> onLinkReceived(String link) async {
    _lastLink = link;
    final pageUrl = _extractUrl(link);
    if (pageUrl == null) {
      emit(const HomeError('No se encontró un enlace válido.'));
      return;
    }

    final videosByUrl = <String, VideoEntity>{};

    try {
      emit(HomeLoading());
      await _collectRepositoryResult(pageUrl, videosByUrl);

      emit(const HomeSniffing('Analizando el código de la página...'));
      await _collectClientResult(pageUrl, videosByUrl);

      emit(const HomeSniffing('Detectando señales en segundo plano...'));
      final candidates = await _streamDetector.sniffVideos(pageUrl);
      for (var index = 0; index < candidates.length; index++) {
        final candidate = candidates[index];
        videosByUrl.putIfAbsent(
          candidate.url,
          () => VideoEntity(
            title: 'Señal ${index + 1}',
            thumbnail: '',
            directUrl: candidate.url,
            type: candidate.type == StreamType.mp4 ? 'recorded' : 'live',
          ),
        );
      }

      if (videosByUrl.isEmpty) {
        emit(
          HomeError(
            'No se detectaron señales. La página puede requerir interacción.',
            pageUrl: pageUrl,
            requiresInteraction: true,
          ),
        );
        return;
      }

      emit(
        HomeVideoLoaded.fromVideos(
          List.unmodifiable(videosByUrl.values),
          pageUrl: pageUrl,
        ),
      );
    } catch (error) {
      emit(HomeError('No se pudo analizar el enlace: $error'));
    }
  }

  Future<void> _collectRepositoryResult(
    String pageUrl,
    Map<String, VideoEntity> videos,
  ) async {
    try {
      final video = await repository.extractVideo(pageUrl);
      videos.putIfAbsent(video.directUrl, () => video);
    } catch (_) {
      // Headless detection remains available when the remote extractor fails.
    }
  }

  Future<void> _collectClientResult(
    String pageUrl,
    Map<String, VideoEntity> videos,
  ) async {
    try {
      final directUrl = await _clientExtractor(pageUrl);
      if (directUrl == null) return;
      videos.putIfAbsent(
        directUrl,
        () => VideoEntity(
          title: 'Señal detectada',
          thumbnail: '',
          directUrl: directUrl,
          type: _isLiveUrl(directUrl) ? 'live' : 'recorded',
        ),
      );
    } catch (_) {
      // Network interception is the final extraction strategy.
    }
  }

  Future<void> loadVideoToCast([VideoEntity? selectedVideo]) async {
    final currentState = state;
    if (currentState is! HomeVideoLoaded) return;

    final video = selectedVideo ?? currentState.video;
    await _castService.loadMedia(
      url: video.directUrl,
      title: video.title,
      imageUrl: video.thumbnail,
      contentType: _contentTypeFor(video.directUrl),
      isLive: video.type == 'live',
    );
  }

  void acceptBrowserResults(List<VideoEntity> videos) {
    if (videos.isEmpty) return;

    final currentState = state;
    final pageUrl = currentState is HomeError
        ? currentState.pageUrl ?? ''
        : _extractUrl(_lastLink ?? '') ?? '';
    final uniqueVideos = <String, VideoEntity>{
      for (final video in videos) video.directUrl: video,
    };

    emit(
      HomeVideoLoaded.fromVideos(
        List.unmodifiable(uniqueVideos.values),
        pageUrl: pageUrl,
      ),
    );
  }

  Future<bool> showCastSelector() => _castService.showRouteSelector();
  Future<bool> stopCast() => _castService.stop();
  Future<bool> pauseCast() => _castService.pause();
  Future<bool> playCast() => _castService.play();
  Future<bool> setVolume(double volume) => _castService.setVolume(volume);
  Future<bool> seekCast(int positionMs) => _castService.seekTo(positionMs);

  void retry() {
    final link = _lastLink;
    if (link == null) {
      reset();
      return;
    }
    onLinkReceived(link);
  }

  void reset() {
    _lastLink = null;
    emit(HomeInitial());
  }

  static String? _extractUrl(String text) {
    final match =
        RegExp(r'https?://[^\s]+', caseSensitive: false).firstMatch(text);
    if (match == null) return null;
    return match.group(0)?.replaceFirst(RegExp(r'[.)\],]+$'), '');
  }

  static bool _isLiveUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') || lower.contains('.mpd');
  }

  static String _contentTypeFor(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.m3u8')) return 'application/x-mpegURL';
    if (lower.contains('.mpd')) return 'application/dash+xml';
    return 'video/mp4';
  }
}
