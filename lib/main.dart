import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:file_picker/file_picker.dart';
import 'package:window_manager/legacy.dart';

import 'models/retro_theme.dart';

import 'package:audio_service/audio_service.dart';

import 'services/artwork_extractor.dart';
import 'services/retro_audio_handler.dart';
import 'services/theme_repository.dart';
import 'widgets/lcd_spectrum_visualizer.dart';
import 'widgets/retro_window.dart';
import 'widgets/theme_studio_dialog.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  if (Platform.isLinux) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(420, 760),
      minimumSize: Size(360, 620),
      title: 'RetroDeck',
      titleBarStyle: TitleBarStyle.hidden,
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  runZonedGuarded(
    () {
      runApp(const RetroDeckApp());
    },
    (error, stack) {
      stderr.writeln('UNCAUGHT ERROR: $error');
      stderr.writeln(stack.toString());
    },
  );
}

class RetroDeckApp extends StatefulWidget {
  const RetroDeckApp({super.key});

  @override
  State<RetroDeckApp> createState() => _RetroDeckAppState();
}

class _RetroDeckAppState extends State<RetroDeckApp> {
  final ThemeRepository _themeRepo = ThemeRepository();
  final List<RetroTheme> _themes = List<RetroTheme>.from(RetroTheme.defaults);
  RetroTheme _currentTheme = RetroTheme.classicSilver;

  late final Player _player;
  RetroAudioHandler? _audioHandler;
  final List<File> _playlist = [];
  int _currentIndex = -1;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String _searchQuery = '';
  Uint8List? _coverBytes;

  @override
  void initState() {
    super.initState();
    _initThemes();
    _player = Player();
    if (Platform.isAndroid) {
      AudioService.init(
        builder: () {
          final h = RetroAudioHandler(_player);
          h.onSkipNext = () {
            if (_currentIndex + 1 < _playlist.length) {
              _playTrack(_currentIndex + 1);
            }
          };
          h.onSkipPrevious = () {
            if (_playlist.isNotEmpty) {
              _playTrack((_currentIndex - 1).clamp(0, _playlist.length - 1));
            }
          };
          _audioHandler = h;
          return h;
        },
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.wavyduckling.retro_deck.audio',
          androidNotificationChannelName: 'RetroDeck Playback',
          androidNotificationOngoing: true,
        ),
      );
    }
    _player.stream.playing.listen((playing) {
      if (mounted) setState(() => _isPlaying = playing);
    });
    _player.stream.position.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _player.stream.duration.listen((dur) {
      if (mounted) setState(() => _duration = dur);
    });
    _player.stream.completed.listen((done) {
      if (done && _currentIndex + 1 < _playlist.length) {
        _playTrack(_currentIndex + 1);
      }
    });
  }

  Future<void> _initThemes() async {
    final custom = await _themeRepo.loadCustomThemes();
    final activeId = await _themeRepo.loadActiveThemeId();
    if (!mounted) return;
    setState(() {
      _themes
        ..clear()
        ..addAll(RetroTheme.defaults)
        ..addAll(custom);
      if (activeId != null) {
        final match = _themes.where((t) => t.id == activeId);
        if (match.isNotEmpty) {
          _currentTheme = match.first;
        }
      }
    });
  }

  Future<void> _selectTheme(RetroTheme theme) async {
    setState(() => _currentTheme = theme);
    await _themeRepo.saveActiveThemeId(theme.id);
  }

  Future<void> _saveOrUpdateCustomTheme(RetroTheme theme) async {
    final idx = _themes.indexWhere((t) => t.id == theme.id);
    setState(() {
      if (idx >= 0) {
        _themes[idx] = theme;
      } else {
        _themes.add(theme);
      }
      _currentTheme = theme;
    });
    await _themeRepo.saveCustomThemes(_themes);
    await _themeRepo.saveActiveThemeId(theme.id);
  }

  Future<void> _deleteCustomTheme(RetroTheme theme) async {
    if (theme.isBuiltIn) return;
    setState(() {
      _themes.removeWhere((t) => t.id == theme.id);
      _currentTheme = RetroTheme.classicSilver;
    });
    await _themeRepo.saveCustomThemes(_themes);
    await _themeRepo.saveActiveThemeId(_currentTheme.id);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _addTracks() async {
    final files = await FilePicker.pickFiles(type: FileType.audio);
    if (files.isEmpty) return;

    setState(() {
      for (final f in files) {
        if (f.path != null) _playlist.add(File(f.path!));
      }
    });

    if (_currentIndex == -1 && _playlist.isNotEmpty) {
      await _playTrack(0);
    }
  }

  Future<void> _playTrack(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    final target = _playlist[index];
    final art = await ArtworkExtractor.extractFromFile(target);
    if (!mounted) return;
    setState(() {
      _currentIndex = index;
      _coverBytes = art;
    });
    await _audioHandler?.setCurrentTrack(
      id: target.path,
      title: target.uri.pathSegments.last,
      artBytes: art,
    );
    await _player.open(Media(target.path));
  }

  String _fmt(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  void _openThemeCreator(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => ThemeStudioDialog(
        initialTheme: _currentTheme,
        allThemes: _themes,
        repository: _themeRepo,
        onThemeApplied: _saveOrUpdateCustomTheme,
        onThemeImported: _saveOrUpdateCustomTheme,
        onThemeDeleted: _deleteCustomTheme,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _currentTheme;
    final currentTitle =
        (_currentIndex >= 0 && _currentIndex < _playlist.length)
        ? _playlist[_currentIndex].uri.pathSegments.last
        : 'NO TRACK LOADED - CLICK ADD TO SELECT AUDIO';

    final filtered = _playlist.asMap().entries.where((e) {
      if (_searchQuery.isEmpty) return true;
      return e.value.uri.pathSegments.last.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
    }).toList();

    final hasWallpaper =
        t.wallpaperPath != null && File(t.wallpaperPath!).existsSync();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Builder(
        builder: (innerContext) => Scaffold(
          backgroundColor: t.backdropColor,
          body: Container(
            decoration: BoxDecoration(
              color: t.backdropColor,
              image: hasWallpaper
                  ? DecorationImage(
                      image: FileImage(File(t.wallpaperPath!)),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. MAIN TRANSPORT WINDOW
                    GestureDetector(
                      onPanStart: (_) {
                        if (Platform.isLinux) windowManager.startDragging();
                      },
                      child: RetroWindow(
                        title: 'RetroDeck // ${t.name}',
                        theme: t,
                        trailingAction: Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                final nextIdx =
                                    (_themes.indexOf(t) + 1) % _themes.length;
                                _selectTheme(_themes[nextIdx]);
                              },
                              child: Icon(
                                Icons.palette,
                                size: 14,
                                color: t.titleBarText,
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _openThemeCreator(innerContext),
                              child: Icon(
                                Icons.add_box,
                                size: 14,
                                color: t.titleBarText,
                              ),
                            ),
                            if (Platform.isLinux) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => windowManager.close(),
                                child: Icon(
                                  Icons.close,
                                  size: 14,
                                  color: t.titleBarText,
                                ),
                              ),
                            ],
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              color: t.screenBg,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        _fmt(_position),
                                        style: TextStyle(
                                          color: t.displayDigits,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          currentTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: t.displayDigits,
                                            fontSize: 12,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  LcdSpectrumVisualizer(
                                    isPlaying: _isPlaying,
                                    theme: t,
                                    barCount: 20,
                                    height: 26,
                                  ),
                                  SliderTheme(
                                    data: SliderThemeData(
                                      trackHeight: 4,
                                      thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 6,
                                      ),
                                      activeTrackColor: t.displayDigits,
                                      inactiveTrackColor: t.windowBorderDark,
                                      thumbColor: t.buttonFace,
                                    ),
                                    child: Slider(
                                      value: _duration.inMilliseconds > 0
                                          ? _position.inMilliseconds
                                                .clamp(
                                                  0,
                                                  _duration.inMilliseconds,
                                                )
                                                .toDouble()
                                          : 0,
                                      max: _duration.inMilliseconds > 0
                                          ? _duration.inMilliseconds.toDouble()
                                          : 1,
                                      onChanged: (v) => _player.seek(
                                        Duration(milliseconds: v.toInt()),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    RetroBevelButton(
                                      label: '|<',
                                      theme: t,
                                      onTap: () => _playTrack(
                                        (_currentIndex - 1).clamp(
                                          0,
                                          _playlist.length - 1,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    RetroBevelButton(
                                      label: _isPlaying ? '||' : '>',
                                      theme: t,
                                      onTap: () => _player.playOrPause(),
                                    ),
                                    const SizedBox(width: 4),
                                    RetroBevelButton(
                                      label: '[]',
                                      theme: t,
                                      onTap: () => _player.stop(),
                                    ),
                                    const SizedBox(width: 4),
                                    RetroBevelButton(
                                      label: '>|',
                                      theme: t,
                                      onTap: () => _playTrack(
                                        (_currentIndex + 1).clamp(
                                          0,
                                          _playlist.length - 1,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                RetroBevelButton(
                                  label: 'THEME STUDIO',
                                  theme: t,
                                  onTap: () => _openThemeCreator(innerContext),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    // 2. ALBUM ART WINDOW
                    RetroWindow(
                      title: 'Album Art',
                      theme: t,
                      child: Container(
                        height: 125,
                        width: double.infinity,
                        color: t.screenBg,
                        padding: const EdgeInsets.all(6),
                        alignment: Alignment.center,
                        child: _coverBytes != null
                            ? Image.memory(_coverBytes!, fit: BoxFit.contain)
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.album,
                                    size: 48,
                                    color: t.displayDigits.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _currentIndex >= 0
                                        ? 'NO EMBEDDED ART'
                                        : 'NO MEDIA',
                                    style: TextStyle(
                                      color: t.trackNormal,
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    // 3. PLAYLIST EDITOR WINDOW
                    RetroWindow(
                      title: 'Playlist Editor',
                      theme: t,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 28,
                            color: t.screenBg,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: TextField(
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v),
                              style: TextStyle(
                                color: t.trackNormal,
                                fontSize: 12,
                                fontFamily: 'monospace',
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search in Playlist...',
                                hintStyle: TextStyle(
                                  color: t.trackNormal.withValues(alpha: 0.5),
                                  fontSize: 12,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            height: 140,
                            child: Container(
                              color: t.screenBg,
                              child: ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder: (context, idx) {
                                  final entry = filtered[idx];
                                  final isCurrent = entry.key == _currentIndex;
                                  return InkWell(
                                    onTap: () => _playTrack(entry.key),
                                    child: Container(
                                      color: isCurrent
                                          ? t.trackActiveBg
                                          : Colors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      child: Text(
                                        '${entry.key + 1}. ${entry.value.uri.pathSegments.last}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: isCurrent
                                              ? t.trackActive
                                              : t.trackNormal,
                                          fontSize: 12,
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              RetroBevelButton(
                                label: '+ ADD',
                                theme: t,
                                onTap: _addTracks,
                              ),
                              const SizedBox(width: 4),
                              RetroBevelButton(
                                label: '- REM',
                                theme: t,
                                onTap: () {
                                  if (_currentIndex >= 0 &&
                                      _currentIndex < _playlist.length) {
                                    setState(() {
                                      _playlist.removeAt(_currentIndex);
                                      _currentIndex = -1;
                                      _coverBytes = null;
                                    });
                                    _player.stop();
                                  }
                                },
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '${_playlist.length} TRACKS',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: t.buttonText,
                                    fontSize: 11,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
