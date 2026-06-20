import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:fluxo/features/home/presentation/bloc/home_cubit.dart';
import 'package:fluxo/features/home/presentation/bloc/home_state.dart';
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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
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
                      return _buildVideoLoadedView(context, state);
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
  }

  Widget _buildHeader(BuildContext context) {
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
          IconButton(
            icon: const Icon(Icons.cast_rounded),
            onPressed: () => platform.invokeMethod('showRouteSelector'),
            tooltip: 'Conectar a TV',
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

  Widget _buildVideoLoadedView(BuildContext context, HomeVideoLoaded state) {
    final video = state.video;
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
              image: video.thumbnail.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(video.thumbnail), fit: BoxFit.cover)
                  : null,
            ),
            child: video.thumbnail.isEmpty
                ? const Icon(Icons.movie_creation_outlined,
                    size: 80, color: Colors.white54)
                : null,
          ),
          const SizedBox(height: 24),
          Text(
            video.title.isEmpty ? "Video Detectado" : video.title,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Chip(
            label: Text(video.type.toUpperCase()),
            backgroundColor: Colors.blueAccent.withValues(alpha: 0.2),
            labelStyle: const TextStyle(color: Colors.blueAccent),
            side: BorderSide.none,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.cast_connected),
              label: const Text("ENVIAR A LA TV",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 4,
              ),
              onPressed: () => context.read<HomeCubit>().loadVideoToCast(),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(height: 40, color: Colors.white24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.stop_circle_outlined,
                    size: 32, color: Colors.redAccent),
                onPressed: () => context.read<HomeCubit>().stopCast(),
                tooltip: "Detener",
              ),
              const SizedBox(width: 20),
              IconButton(
                icon: const Icon(Icons.play_circle_fill,
                    size: 48, color: Colors.blue),
                onPressed: () => context.read<HomeCubit>().playCast(),
                tooltip: "Reproducir",
              ),
              const SizedBox(width: 20),
              IconButton(
                icon: const Icon(Icons.pause_circle_outlined,
                    size: 32, color: Colors.white70),
                onPressed: () => context.read<HomeCubit>().pauseCast(),
                tooltip: "Pausar",
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(BuildContext context, HomeError state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            state.message,
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => context.read<HomeCubit>().retry(),
            child: const Text('Intentar de nuevo'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            icon: const Icon(Icons.open_in_browser, color: Colors.blueAccent),
            label: const Text('Probar Navegador Web',
                style: TextStyle(color: Colors.blueAccent)),
            onPressed: () {
              final link = context.read<HomeCubit>().currentLink;
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => WebCasterScreen(
                          initialUrl: link ??
                              "https://librefutboltv.su/home/directv-sports/")));
            },
          )
        ],
      ),
    );
  }
}
