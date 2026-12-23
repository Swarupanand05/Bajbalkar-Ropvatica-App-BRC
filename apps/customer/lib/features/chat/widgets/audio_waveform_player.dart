import 'dart:math';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioWaveformPlayer extends StatefulWidget {
  final String audioUrl;
  final int durationSeconds;
  final bool isSender;

  const AudioWaveformPlayer({
    super.key,
    required this.audioUrl,
    this.durationSeconds = 15,
    this.isSender = false,
  });

  @override
  State<AudioWaveformPlayer> createState() => _AudioWaveformPlayerState();
}

class _AudioWaveformPlayerState extends State<AudioWaveformPlayer> {
  late final AudioPlayer _player;
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  double _playbackSpeed = 1.0;
  late final List<double> _waveformAmplitudes;

  @override
  void initState() {
    super.initState();
    _totalDuration = Duration(seconds: widget.durationSeconds > 0 ? widget.durationSeconds : 15);
    _generateWaveform();
    _initAudioPlayer();
  }

  void _generateWaveform() {
    // Generate deterministic pleasing organic amplitude bars
    final random = Random(widget.audioUrl.hashCode);
    _waveformAmplitudes = List.generate(32, (index) {
      // Natural speech cadence pattern
      final base = sin(index / 32 * pi) * 0.8 + 0.2;
      final noise = (random.nextDouble() * 0.4) - 0.2;
      return (base + noise).clamp(0.18, 1.0);
    });
  }

  Future<void> _initAudioPlayer() async {
    _player = AudioPlayer();

    _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });
      }
    });

    _player.onPositionChanged.listen((pos) {
      if (mounted) {
        setState(() {
          _currentPosition = pos;
        });
      }
    });

    _player.onDurationChanged.listen((dur) {
      if (mounted && dur.inMilliseconds > 0) {
        setState(() {
          _totalDuration = dur;
        });
      }
    });

    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _currentPosition = Duration.zero;
        });
      }
    });
  }

  Future<void> _togglePlayPause() async {
    try {
      if (_isPlaying) {
        await _player.pause();
      } else {
        if (_currentPosition >= _totalDuration && _totalDuration.inMilliseconds > 0) {
          await _player.seek(Duration.zero);
        }
        if (widget.audioUrl.startsWith('http')) {
          await _player.play(UrlSource(widget.audioUrl));
        } else {
          await _player.play(DeviceFileSource(widget.audioUrl));
        }
      }
    } catch (e) {
      debugPrint('[AudioPlayer] Playback error: $e');
    }
  }

  Future<void> _cycleSpeed() async {
    double nextSpeed = 1.0;
    if (_playbackSpeed == 1.0) {
      nextSpeed = 1.5;
    } else if (_playbackSpeed == 1.5) {
      nextSpeed = 2.0;
    } else {
      nextSpeed = 1.0;
    }

    if (mounted) {
      setState(() => _playbackSpeed = nextSpeed);
    }

    try {
      await _player.setPlaybackRate(nextSpeed);
    } catch (e) {
      debugPrint('[AudioPlayer] Playback rate set notice: $e');
    }
  }

  void _onWaveformTap(double relativeX) {
    if (_totalDuration.inMilliseconds > 0) {
      final targetMs = (_totalDuration.inMilliseconds * relativeX.clamp(0.0, 1.0)).toInt();
      _player.seek(Duration(milliseconds: targetMs));
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryThemeColor = widget.isSender ? const Color(0xFF005D4B) : const Color(0xFF008069);
    final activeWaveColor = widget.isSender ? const Color(0xFF005D4B) : const Color(0xFF00A884);
    final inactiveWaveColor = widget.isSender ? Colors.black.withOpacity(0.2) : Colors.grey.shade400;

    final double progress = _totalDuration.inMilliseconds > 0
        ? (_currentPosition.inMilliseconds / _totalDuration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      constraints: const BoxConstraints(maxWidth: 290),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Play/Pause circular button
              GestureDetector(
                onTap: _togglePlayPause,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: primaryThemeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Amplitude waveform visualization & scrubber
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onHorizontalDragUpdate: (details) {
                        final rel = details.localPosition.dx / constraints.maxWidth;
                        _onWaveformTap(rel);
                      },
                      onTapDown: (details) {
                        final rel = details.localPosition.dx / constraints.maxWidth;
                        _onWaveformTap(rel);
                      },
                      child: SizedBox(
                        height: 36,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(_waveformAmplitudes.length, (i) {
                            final barProgress = i / _waveformAmplitudes.length;
                            final isPassed = barProgress <= progress;
                            final heightFactor = _waveformAmplitudes[i];

                            return Container(
                              width: 3.2,
                              height: 34 * heightFactor,
                              decoration: BoxDecoration(
                                color: isPassed ? activeWaveColor : inactiveWaveColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            );
                          }),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(width: 8),

              // Playback Speed pill button (1x / 1.5x / 2x)
              GestureDetector(
                onTap: _cycleSpeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: primaryThemeColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: primaryThemeColor.withOpacity(0.3), width: 1),
                  ),
                  child: Text(
                    '${_playbackSpeed == 1.0 ? '1' : _playbackSpeed.toString()}x',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: primaryThemeColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isPlaying ? _formatDuration(_currentPosition) : _formatDuration(_totalDuration),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Icon(
                  Icons.mic,
                  size: 14,
                  color: primaryThemeColor.withOpacity(0.7),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
