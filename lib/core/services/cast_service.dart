import 'dart:async';

import 'package:flutter/services.dart';

enum CastPlayerState { idle, buffering, playing, paused, unknown }

class CastState {
  final bool isConnected;
  final String? deviceName;
  final CastPlayerState playerState;
  final int positionMs;
  final int durationMs;
  final double volume;
  final bool isLive;

  const CastState({
    this.isConnected = false,
    this.deviceName,
    this.playerState = CastPlayerState.idle,
    this.positionMs = 0,
    this.durationMs = 0,
    this.volume = 0,
    this.isLive = false,
  });

  bool get canControl => isConnected && playerState != CastPlayerState.idle;
  bool get canSeek => canControl && !isLive && durationMs > 0;

  factory CastState.fromMap(Map<Object?, Object?> map) {
    return CastState(
      isConnected: map['connected'] == true,
      deviceName: map['deviceName'] as String?,
      playerState: _playerStateFrom(map['playerState'] as String?),
      positionMs: (map['positionMs'] as num?)?.round() ?? 0,
      durationMs: (map['durationMs'] as num?)?.round() ?? 0,
      volume: ((map['volume'] as num?)?.toDouble() ?? 0).clamp(0, 1),
      isLive: map['isLive'] == true,
    );
  }

  static CastPlayerState _playerStateFrom(String? value) {
    return switch (value) {
      'buffering' => CastPlayerState.buffering,
      'playing' => CastPlayerState.playing,
      'paused' => CastPlayerState.paused,
      'idle' => CastPlayerState.idle,
      _ => CastPlayerState.unknown,
    };
  }
}

class CastService {
  static const MethodChannel _channel = MethodChannel('com.fluxo.fluxo/cast');
  final StreamController<CastState> _states = StreamController.broadcast();

  CastState _currentState = const CastState();

  CastState get currentState => _currentState;
  Stream<CastState> get states => _states.stream;

  Future<bool> init() async {
    _channel.setMethodCallHandler(_handleNativeCall);
    final initialized = await _invokeBool('initCast');
    await refreshState();
    return initialized;
  }

  Future<void> refreshState() async {
    try {
      final map = await _channel.invokeMapMethod<Object?, Object?>(
        'getCastState',
      );
      if (map != null) _publish(CastState.fromMap(map));
    } on PlatformException {
      _publish(const CastState());
    }
  }

  Future<bool> loadMedia({
    required String url,
    String? title,
    String? subtitle,
    String? imageUrl,
    String? contentType = 'video/mp4',
    bool isLive = false,
  }) async {
    return _invokeBool('loadMedia', {
      'url': url,
      'title': title,
      'subtitle': subtitle,
      'imageUrl': imageUrl,
      'contentType': contentType,
      'isLive': isLive,
    });
  }

  Future<bool> showRouteSelector() => _invokeBool('showRouteSelector');
  Future<bool> play() => _invokeBool('play');
  Future<bool> pause() => _invokeBool('pause');
  Future<bool> stop() => _invokeBool('stop');

  Future<bool> seekTo(int positionMs) {
    if (!_currentState.canSeek) return Future.value(false);
    final position = positionMs.clamp(0, _currentState.durationMs);
    return _invokeBool('seek', {'position': position});
  }

  Future<bool> setVolume(double volume) {
    if (!_currentState.isConnected) return Future.value(false);
    return _invokeBool('setVolume', {'volume': volume.clamp(0, 1)});
  }

  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _states.close();
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onCastStateChanged') return;
    final arguments = call.arguments;
    if (arguments is Map) {
      _publish(CastState.fromMap(arguments.cast<Object?, Object?>()));
    }
  }

  Future<bool> _invokeBool(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<bool>(method, arguments) ?? false;
    } on PlatformException {
      return false;
    }
  }

  void _publish(CastState state) {
    _currentState = state;
    if (!_states.isClosed) _states.add(state);
  }
}
