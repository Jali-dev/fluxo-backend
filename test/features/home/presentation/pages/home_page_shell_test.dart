import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxo/core/theme/app_theme.dart';
import 'package:fluxo/features/home/domain/entities/video_entity.dart';
import 'package:fluxo/features/home/domain/repositories/video_repository.dart';
import 'package:fluxo/features/home/presentation/bloc/home_cubit.dart';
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
}

class _UnusedRepository implements VideoRepository {
  @override
  Future<VideoEntity> extractVideo(String socialUrl) =>
      throw UnimplementedError();
}
