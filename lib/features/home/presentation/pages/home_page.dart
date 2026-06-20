import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:fluxo/core/services/cast_service.dart';
import 'package:fluxo/features/home/domain/entities/video_entity.dart';
import 'package:fluxo/features/home/presentation/bloc/home_cubit.dart';
import 'package:fluxo/features/home/presentation/bloc/home_state.dart';
import 'package:fluxo/features/home/presentation/widgets/cast_controls.dart';
import 'package:fluxo/features/web_caster/screens/web_caster_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const platform = MethodChannel('com.fluxo.fluxo/cast');

  @override
  void initState() {
    super.initState();
    _checkInitialLink();
    platform.setMethodCallHandler((call) async {
      if (call.method == "onLinkReceived") {
        debugPrint("Native link received: ${call.arguments}");
        if (call.arguments is String) {
          _processLink(call.arguments);
        }
      }
    });
  }

  Future<void> _checkInitialLink() async {
    try {
      final String? url = await platform.invokeMethod('getInitialLink');
      if (url != null && url.isNotEmpty) {
        debugPrint("Initial link found: $url");
        _processLink(url);
      }
    } catch (e) {
      debugPrint("Error checking initial link: $e");
    }
  }

  void _processLink(String link) {
    debugPrint("Link received: $link");
    context.read<HomeCubit>().onLinkReceived(link);
  }

  Future<void> _detectFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;

    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay un enlace en el portapapeles.')),
      );
      return;
    }

    _processLink(text);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HomeCubit>();
    return StreamBuilder<CastState>(
      stream: cubit.castStates,
      initialData: cubit.castState,
      builder: (context, snapshot) {
        final castState = snapshot.data ?? const CastState();
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(context, castState),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: BlocBuilder<HomeCubit, HomeState>(
                      builder: (context, state) {
                        if (state is HomeInitial) {
                          return _buildInitialView();
                        } else if (state is HomeLoading) {
                          return _buildLoadingView();
                        } else if (state is HomeSniffing) {
                          return _buildSniffingView(state);
                        } else if (state is HomeVideoLoaded) {
                          return _buildVideoLoadedView(
                              context, state, castState);
                        } else if (state is HomeError) {
                          return _buildErrorView(context, state);
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, CastState castState) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Fluxo', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Detecta señales y envíalas a tu TV',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => context.read<HomeCubit>().showCastSelector(),
            icon: Icon(
              castState.isConnected ? Icons.cast_connected : Icons.cast_rounded,
            ),
            label: Text(
              castState.isConnected
                  ? castState.deviceName ?? 'Conectado'
                  : 'Conectar',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialView() {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Semantics(
                  button: true,
                  label: 'Detectar señales desde el portapapeles',
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _detectFromClipboard,
                      child: const SizedBox.square(
                        dimension: 168,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              right: 28,
                              top: 28,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(0xFF73D6C4),
                                  shape: BoxShape.circle,
                                ),
                                child: SizedBox.square(dimension: 8),
                              ),
                            ),
                            Icon(
                              Icons.play_arrow_rounded,
                              size: 64,
                              color: Color(0xFF0D1418),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Detectar señales',
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Copia el enlace de la página. Fluxo buscará las señales '
                  'sin abrir el navegador.',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _detectFromClipboard,
                    icon: const Icon(Icons.link_rounded),
                    label: const Text('Pegar enlace'),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'También puedes compartir un enlace directamente con Fluxo.',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingView() {
    return _buildDetectionStatus(
      title: 'Preparando análisis',
      message: 'Validando el enlace compartido...',
    );
  }

  Widget _buildSniffingView(HomeSniffing state) {
    return _buildDetectionStatus(
      title: 'Detectando señales',
      message: state.message,
    );
  }

  Widget _buildDetectionStatus({
    required String title,
    required String message,
  }) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 152,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ...[48.0, 88.0, 128.0].map(
                  (size) => Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox.square(
                  dimension: 72,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const Icon(Icons.radar_rounded, color: Colors.white),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildVideoLoadedView(
    BuildContext context,
    HomeVideoLoaded state,
    CastState castState,
  ) {
    final theme = Theme.of(context);
    final videos = state.videos;
    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      children: [
        Text(
          '${videos.length} ${videos.length == 1 ? 'señal encontrada' : 'señales encontradas'}',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'Selecciona una señal para enviarla a tu TV.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        ...videos.asMap().entries.map((entry) {
          final index = entry.key;
          final video = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.colorScheme.outline),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.title.isEmpty
                                ? 'Señal ${index + 1}'
                                : video.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _streamFormat(video.directUrl),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (castState.isConnected)
                      TextButton.icon(
                        key: ValueKey('cast-source-$index'),
                        onPressed: () =>
                            context.read<HomeCubit>().loadVideoToCast(video),
                        icon: const Icon(Icons.cast_rounded, size: 20),
                        label: const Text('Enviar'),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
        if (castState.canControl) ...[
          const SizedBox(height: 8),
          CastControls(
            state: castState,
            onPlay: context.read<HomeCubit>().playCast,
            onPause: context.read<HomeCubit>().pauseCast,
            onStop: context.read<HomeCubit>().stopCast,
            onVolume: context.read<HomeCubit>().setVolume,
            onSeek: context.read<HomeCubit>().seekCast,
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.read<HomeCubit>().reset(),
          icon: const Icon(Icons.add_link_rounded),
          label: const Text('Analizar otro enlace'),
        ),
      ],
    );
  }

  String _streamFormat(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.m3u8')) return 'HLS · En vivo';
    if (lower.contains('.mpd')) return 'DASH · En vivo';
    return 'MP4 · Video';
  }

  Future<void> _openBrowserFallback(HomeError state) async {
    final pageUrl = state.pageUrl;
    if (pageUrl == null) return;

    final videos = await Navigator.push<List<VideoEntity>>(
      context,
      MaterialPageRoute(
        builder: (_) => WebCasterScreen(initialUrl: pageUrl),
      ),
    );
    if (!mounted || videos == null || videos.isEmpty) return;
    context.read<HomeCubit>().acceptBrowserResults(videos);
  }

  Widget _buildErrorView(BuildContext context, HomeError state) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            state.requiresInteraction
                ? Icons.touch_app_rounded
                : Icons.error_outline_rounded,
            size: 56,
            color: state.requiresInteraction
                ? theme.colorScheme.primary
                : theme.colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            state.message,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => context.read<HomeCubit>().retry(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Intentar de nuevo'),
          ),
          if (state.requiresInteraction && state.pageUrl != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.open_in_browser_rounded),
              label: const Text('Abrir navegador'),
              onPressed: () => _openBrowserFallback(state),
            ),
          ],
        ],
      ),
    );
  }
}
