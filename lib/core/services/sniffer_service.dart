import 'dart:async';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:fluxo/core/services/stream_candidate.dart';

abstract class StreamDetector {
  Future<List<StreamCandidate>> sniffVideos(
    String pageUrl, {
    Duration timeout = const Duration(seconds: 25),
    Duration quietPeriod = const Duration(seconds: 3),
    int maxCandidates = 12,
  });
}

class SnifferService implements StreamDetector {
  HeadlessInAppWebView? _activeWebView;

  @override
  Future<List<StreamCandidate>> sniffVideos(
    String pageUrl, {
    Duration timeout = const Duration(seconds: 25),
    Duration quietPeriod = const Duration(seconds: 3),
    int maxCandidates = 12,
  }) async {
    await _disposeActiveView();

    final completer = Completer<List<StreamCandidate>>();
    final candidates = StreamCandidateSet(maxCandidates: maxCandidates);
    Timer? quietTimer;

    Future<void> complete() async {
      if (completer.isCompleted) return;
      quietTimer?.cancel();
      completer.complete(candidates.values);
      await _disposeActiveView();
    }

    final timeoutTimer = Timer(timeout, complete);

    void collect(String url) {
      if (!candidates.addUrl(url)) return;

      quietTimer?.cancel();
      quietTimer = Timer(quietPeriod, complete);

      if (candidates.values.length >= maxCandidates) {
        complete();
      }
    }

    try {
      _activeWebView = HeadlessInAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(pageUrl)),
        initialSettings: InAppWebViewSettings(
          isInspectable: true,
          mediaPlaybackRequiresUserGesture: false,
          allowsInlineMediaPlayback: true,
          useShouldInterceptRequest: true,
          javaScriptEnabled: true,
          userAgent: 'Mozilla/5.0 (Linux; Android 10; K) '
              'AppleWebKit/537.36 (KHTML, like Gecko) '
              'Chrome/120.0.0.0 Mobile Safari/537.36',
        ),
        onLoadStop: (controller, _) async {
          try {
            final sources = await controller.evaluateJavascript(
              source: '''
                (function() {
                  const sources = [];
                  document.querySelectorAll('video, video source').forEach((node) => {
                    const source = node.currentSrc || node.src;
                    if (source) sources.push(source);
                  });
                  document.querySelectorAll('video').forEach((video) => {
                    video.muted = true;
                    video.play().catch(() => {});
                  });
                  return sources;
                })();
              ''',
            );

            if (sources is List) {
              for (final source in sources.whereType<String>()) {
                collect(source);
              }
            }
          } catch (_) {
            // Network interception continues when page scripts cannot be read.
          }
        },
        shouldInterceptRequest: (_, request) async {
          collect(request.url.toString());
          return null;
        },
      );

      await _activeWebView?.run();
      return await completer.future;
    } catch (_) {
      if (!completer.isCompleted) {
        completer.complete(candidates.values);
      }
      return completer.future;
    } finally {
      timeoutTimer.cancel();
      quietTimer?.cancel();
      await _disposeActiveView();
    }
  }

  Future<String?> sniffVideo(
    String pageUrl, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final videos = await sniffVideos(pageUrl, timeout: timeout);
    return videos.isEmpty ? null : videos.first.url;
  }

  Future<void> _disposeActiveView() async {
    final view = _activeWebView;
    _activeWebView = null;
    try {
      await view?.dispose();
    } catch (_) {
      // Disposal must not hide a completed detection result.
    }
  }
}
