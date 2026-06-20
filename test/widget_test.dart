import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxo/features/home/domain/entities/video_entity.dart';
import 'package:fluxo/features/home/domain/repositories/video_repository.dart';
import 'package:fluxo/features/home/presentation/bloc/home_cubit.dart';
import 'package:fluxo/injection_container.dart' as di;
import 'package:fluxo/main.dart';

void main() {
  const channel = MethodChannel('com.fluxo.fluxo/cast');

  setUp(() async {
    await di.sl.reset();
    di.sl.registerFactory<HomeCubit>(
      () => HomeCubit(repository: _UnusedRepository()),
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await di.sl.reset();
  });

  testWidgets('Fluxo app smoke test', (tester) async {
    await tester.pumpWidget(const FluxoApp());
    await tester.pump();

    expect(find.text('Fluxo'), findsOneWidget);
    expect(find.text('Pegar enlace'), findsOneWidget);
  });
}

class _UnusedRepository implements VideoRepository {
  @override
  Future<VideoEntity> extractVideo(String socialUrl) =>
      throw UnimplementedError();
}
