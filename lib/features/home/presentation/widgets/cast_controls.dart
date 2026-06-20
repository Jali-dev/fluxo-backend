import 'package:flutter/material.dart';
import 'package:fluxo/core/services/cast_service.dart';

typedef CastAction = Future<bool> Function();
typedef CastDoubleAction = Future<bool> Function(double value);
typedef CastIntAction = Future<bool> Function(int value);

class CastControls extends StatefulWidget {
  final CastState state;
  final CastAction onPlay;
  final CastAction onPause;
  final CastAction onStop;
  final CastDoubleAction onVolume;
  final CastIntAction onSeek;

  const CastControls({
    super.key,
    required this.state,
    required this.onPlay,
    required this.onPause,
    required this.onStop,
    required this.onVolume,
    required this.onSeek,
  });

  @override
  State<CastControls> createState() => _CastControlsState();
}

class _CastControlsState extends State<CastControls> {
  double? _volumeDrag;
  double? _positionDrag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;
    final isPlaying = state.playerState == CastPlayerState.playing ||
        state.playerState == CastPlayerState.buffering;
    final volume = (_volumeDrag ?? state.volume).clamp(0.0, 1.0);
    final position = (_positionDrag ?? state.positionMs.toDouble()).clamp(
      0.0,
      state.durationMs.toDouble(),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tv_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.deviceName ?? 'Dispositivo Cast',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  state.isLive ? 'EN VIVO' : 'REPRODUCIENDO',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            if (state.canSeek) ...[
              const SizedBox(height: 16),
              Slider(
                key: const ValueKey('cast-seek'),
                value: position,
                min: 0,
                max: state.durationMs.toDouble(),
                onChanged: (value) => setState(() => _positionDrag = value),
                onChangeEnd: (value) async {
                  await _run(widget.onSeek(value.round()));
                  if (mounted) setState(() => _positionDrag = null);
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_duration(position.round()),
                      style: theme.textTheme.bodyMedium),
                  Text(_duration(state.durationMs),
                      style: theme.textTheme.bodyMedium),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => _run(
                    isPlaying ? widget.onPause() : widget.onPlay(),
                  ),
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 36,
                  ),
                  tooltip: isPlaying ? 'Pausar' : 'Reproducir',
                ),
                const SizedBox(width: 20),
                IconButton(
                  onPressed: () => _run(widget.onStop()),
                  icon: const Icon(Icons.stop_rounded),
                  tooltip: 'Detener',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.volume_down_rounded),
                Expanded(
                  child: Slider(
                    key: const ValueKey('cast-volume'),
                    value: volume,
                    onChanged: (value) => setState(() => _volumeDrag = value),
                    onChangeEnd: (value) async {
                      await _run(widget.onVolume(value));
                      if (mounted) setState(() => _volumeDrag = null);
                    },
                  ),
                ),
                Text('${(volume * 100).round()}%'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _duration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _run(Future<bool> operation) async {
    if (await operation || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('El control remoto no respondió.')),
    );
  }
}
