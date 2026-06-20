import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxo/core/services/cast_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fluxo.fluxo/cast');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('loads the current native Cast state during initialization', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getCastState') return _connectedState;
      return true;
    });
    final service = CastService();

    await service.init();

    expect(service.currentState.isConnected, isTrue);
    expect(service.currentState.deviceName, 'Sala de estar');
    expect(service.currentState.canSeek, isTrue);
    expect(service.currentState.volume, 0.65);
    await service.dispose();
  });

  test('publishes native state changes to Flutter listeners', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getCastState') return _connectedState;
      return true;
    });
    final service = CastService();
    await service.init();
    final nextState = service.states.first;

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onCastStateChanged', {
          'connected': true,
          'deviceName': 'Aula 2',
          'playerState': 'paused',
          'positionMs': 5000,
          'durationMs': 0,
          'volume': 0.4,
          'isLive': true,
        }),
      ),
      (_) {},
    );

    final state = await nextState;
    expect(state.deviceName, 'Aula 2');
    expect(state.playerState, CastPlayerState.paused);
    expect(state.canSeek, isFalse);
    await service.dispose();
  });

  test('returns false when a native control cannot execute', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getCastState') return const {'connected': false};
      if (call.method == 'play') return false;
      return true;
    });
    final service = CastService();
    await service.init();

    expect(await service.play(), isFalse);
    await service.dispose();
  });
}

const _connectedState = {
  'connected': true,
  'deviceName': 'Sala de estar',
  'playerState': 'playing',
  'positionMs': 15000,
  'durationMs': 60000,
  'volume': 0.65,
  'isLive': false,
};
