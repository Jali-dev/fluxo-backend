enum StreamType { hls, dash, mp4 }

class StreamCandidate {
  final String url;
  final StreamType type;

  const StreamCandidate({required this.url, required this.type});

  String get contentType => switch (type) {
        StreamType.hls => 'application/x-mpegURL',
        StreamType.dash => 'application/dash+xml',
        StreamType.mp4 => 'video/mp4',
      };

  String get label => switch (type) {
        StreamType.hls => 'HLS',
        StreamType.dash => 'DASH',
        StreamType.mp4 => 'MP4',
      };

  static StreamCandidate? fromUrl(String rawUrl) {
    final url = rawUrl.trim();
    final lower = url.toLowerCase();
    final uri = Uri.tryParse(url);

    if (url.isEmpty || uri == null || !uri.hasScheme) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (_isBlockedRequest(uri, lower)) return null;

    final type = _detectType(uri, lower);
    if (type == null) return null;

    return StreamCandidate(url: url, type: type);
  }

  static StreamType? _detectType(Uri uri, String lowerUrl) {
    if (lowerUrl.contains('.m3u8')) return StreamType.hls;
    if (lowerUrl.contains('.mpd')) return StreamType.dash;
    if (lowerUrl.contains('.mp4')) return StreamType.mp4;
    final host = uri.host.toLowerCase();
    if (host.contains('googlevideo.com') || host.contains('fbcdn.net')) {
      return StreamType.mp4;
    }
    return null;
  }

  static bool _isBlockedRequest(Uri uri, String lowerUrl) {
    if (lowerUrl.contains('bytestart') ||
        lowerUrl.contains('byteend') ||
        lowerUrl.contains('range=')) {
      return true;
    }

    final host = uri.host.toLowerCase();
    if (host.contains('google-analytics') ||
        host.contains('doubleclick') ||
        host.contains('analytics.')) {
      return true;
    }

    final path = uri.path.toLowerCase();
    const blockedExtensions = [
      '.ts',
      '.css',
      '.js',
      '.json',
      '.xml',
      '.vtt',
      '.srt',
      '.png',
      '.jpg',
      '.jpeg',
      '.gif',
      '.svg',
      '.ico',
      '.woff',
      '.woff2',
      '.ttf',
    ];

    return blockedExtensions.any(path.endsWith);
  }
}

class StreamCandidateSet {
  final int maxCandidates;
  final Map<String, StreamCandidate> _candidates = {};

  StreamCandidateSet({this.maxCandidates = 12}) : assert(maxCandidates > 0);

  List<StreamCandidate> get values => List.unmodifiable(_candidates.values);

  bool addUrl(String url) {
    if (_candidates.length >= maxCandidates) return false;

    final candidate = StreamCandidate.fromUrl(url);
    if (candidate == null) return false;
    if (_candidates.containsKey(candidate.url)) return false;

    _candidates[candidate.url] = candidate;
    return true;
  }
}
