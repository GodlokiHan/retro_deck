import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/retro_theme.dart';
import '../services/theme_repository.dart';
import 'retro_window.dart';

class ThemeStudioDialog extends StatefulWidget {
  final RetroTheme initialTheme;
  final List<RetroTheme> allThemes;
  final ThemeRepository repository;
  final ValueChanged<RetroTheme> onThemeApplied;
  final ValueChanged<RetroTheme> onThemeImported;
  final ValueChanged<RetroTheme>? onThemeDeleted;

  const ThemeStudioDialog({
    super.key,
    required this.initialTheme,
    required this.allThemes,
    required this.repository,
    required this.onThemeApplied,
    required this.onThemeImported,
    this.onThemeDeleted,
  });

  @override
  State<ThemeStudioDialog> createState() => _ThemeStudioDialogState();
}

class _ThemeStudioDialogState extends State<ThemeStudioDialog> {
  late TextEditingController _nameController;
  late TextEditingController _authorController;

  late Color _backdropColor;
  late Color _windowBg;
  late Color _titleStart;
  late Color _titleEnd;
  late Color _screenBg;
  late Color _displayDigits;
  late Color _trackActive;
  String? _wallpaperPath;
  String _statusMsg = '';

  static const List<Color> _swatches = [
    Color(0xFFB8C0CC),
    Color(0xFF181626),
    Color(0xFF292B36),
    Color(0xFF2B2115),
    Color(0xFF1D3528),
    Color(0xFF3B1E2B),
    Color(0xFF0A246A),
    Color(0xFF3A0CA3),
    Color(0xFFF72585),
    Color(0xFF0B1938),
    Color(0xFF09090D),
    Color(0xFF000000),
    Color(0xFF7CE8FF),
    Color(0xFF39FF14),
    Color(0xFFFFB000),
    Color(0xFFFF2A85),
    Color(0xFFFFBE0B),
    Color(0xFFFFFFFF),
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.initialTheme;
    _nameController = TextEditingController(
      text: t.isBuiltIn ? '\${t.name} Custom' : t.name,
    );
    _authorController = TextEditingController(text: t.author);
    _backdropColor = t.backdropColor;
    _windowBg = t.windowBg;
    _titleStart = t.titleBarStart;
    _titleEnd = t.titleBarEnd;
    _screenBg = t.screenBg;
    _displayDigits = t.displayDigits;
    _trackActive = t.trackActive;
    _wallpaperPath = t.wallpaperPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  RetroTheme _buildDraftTheme({String? overrideId}) {
    final isLightFrame = _windowBg.computeLuminance() > 0.42;
    final isLightScreen = _screenBg.computeLuminance() > 0.42;

    return RetroTheme(
      id: overrideId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim().isEmpty ? 'Custom Skin' : _nameController.text.trim(),
      author: _authorController.text.trim().isEmpty ? 'User' : _authorController.text.trim(),
      isBuiltIn: false,
      wallpaperPath: _wallpaperPath,
      backdropColor: _backdropColor,
      windowBg: _windowBg,
      windowBorderLight: isLightFrame ? Colors.white : Colors.white.withValues(alpha: 0.35),
      windowBorderDark: Colors.black.withValues(alpha: 0.85),
      titleBarStart: _titleStart,
      titleBarEnd: _titleEnd,
      titleBarText: _titleStart.computeLuminance() > 0.55 ? Colors.black : Colors.white,
      screenBg: _screenBg,
      displayDigits: _displayDigits,
      trackNormal: isLightScreen ? Colors.black87 : const Color(0xFFE4ECF7),
      trackActive: _trackActive,
      trackActiveBg: _trackActive.withValues(alpha: 0.22),
      buttonFace: Color.lerp(_windowBg, isLightFrame ? Colors.white : Colors.black, 0.14)!,
      buttonText: isLightFrame ? const Color(0xFF10141D) : const Color(0xFFF2F5FA),
      vizLow: _displayDigits,
      vizHigh: _trackActive,
    );
  }

  Future<void> _pickWallpaper() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty || files.first.path == null) return;
    setState(() {
      _wallpaperPath = files.first.path!;
      _statusMsg = 'Wallpaper attached';
    });
  }

  Future<void> _exportZip() async {
    final dirPath = await FilePicker.getDirectoryPath();
    if (dirPath == null) return;
    final draft = _buildDraftTheme();
    await widget.repository.exportThemeZip(draft, dirPath);
    if (!mounted) return;
    setState(() => _statusMsg = 'Exported .rdtheme.zip');
  }

  Future<void> _importZip() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip', 'json'],
    );
    if (files.isEmpty || files.first.path == null) return;
    final imported = await widget.repository.importThemeFile(files.first.path!);
    if (imported == null) {
      if (!mounted) return;
      setState(() => _statusMsg = 'Invalid theme archive');
      return;
    }
    widget.onThemeImported(imported);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _saveAndApply() async {
    final id = widget.initialTheme.isBuiltIn
        ? DateTime.now().millisecondsSinceEpoch.toString()
        : widget.initialTheme.id;

    String? storedWallpaper = _wallpaperPath;
    if (_wallpaperPath != null) {
      storedWallpaper = await widget.repository.copyWallpaperToStorage(_wallpaperPath!, id);
    }

    final savedTheme = _buildDraftTheme(overrideId: id).copyWith(
      wallpaperPath: storedWallpaper,
    );
    widget.onThemeApplied(savedTheme);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Widget _channelPicker(String label, Color current, ValueChanged<Color> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: current,
                  border: Border.all(color: Colors.white, width: 1),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: widget.initialTheme.buttonText,
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 22,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _swatches.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (_, i) {
                final c = _swatches[i];
                final selected = c.toARGB32() == current.toARGB32();
                return GestureDetector(
                  onTap: () => onChanged(c),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: c,
                      border: Border.all(
                        color: selected ? Colors.yellowAccent : Colors.white54,
                        width: selected ? 2 : 1,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hostTheme = widget.initialTheme;
    final preview = _buildDraftTheme();

    return Dialog(
      backgroundColor: hostTheme.windowBg,
      insetPadding: const EdgeInsets.all(14),
      child: Container(
        decoration: BoxDecoration(
          color: hostTheme.windowBg,
          border: Border(
            top: BorderSide(color: hostTheme.windowBorderLight, width: 2),
            left: BorderSide(color: hostTheme.windowBorderLight, width: 2),
            right: BorderSide(color: hostTheme.windowBorderDark, width: 2),
            bottom: BorderSide(color: hostTheme.windowBorderDark, width: 2),
          ),
        ),
        padding: const EdgeInsets.all(8),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Titlebar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [hostTheme.titleBarStart, hostTheme.titleBarEnd],
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      'THEME STUDIO // SKIN WORKSHOP',
                      style: TextStyle(
                        color: hostTheme.titleBarText,
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Icon(Icons.close, size: 15, color: hostTheme.titleBarText),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Live Preview Box
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: preview.backdropColor,
                  image: (_wallpaperPath != null && File(_wallpaperPath!).existsSync())
                      ? DecorationImage(
                          image: FileImage(File(_wallpaperPath!)),
                          fit: BoxFit.cover,
                          opacity: 0.75,
                        )
                      : null,
                  border: Border.all(color: hostTheme.windowBorderDark),
                ),
                child: RetroWindow(
                  title: 'PREVIEW // \${preview.name}',
                  theme: preview,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    color: preview.screenBg,
                    child: Row(
                      children: [
                        Text(
                          '02:45',
                          style: TextStyle(
                            color: preview.displayDigits,
                            fontFamily: 'monospace',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            color: preview.trackActiveBg,
                            child: Text(
                              '01. CYBER_SYNTH.FLAC',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: preview.trackActive,
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Name & Author Fields
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _nameController,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        color: hostTheme.buttonText,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Skin Name',
                        labelStyle: TextStyle(color: hostTheme.buttonText, fontSize: 11),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _authorController,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        color: hostTheme.buttonText,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Author',
                        labelStyle: TextStyle(color: hostTheme.buttonText, fontSize: 11),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Color Channels
              _channelPicker('WINDOW FRAME', _windowBg, (c) => setState(() => _windowBg = c)),
              _channelPicker('TITLEBAR START', _titleStart, (c) => setState(() => _titleStart = c)),
              _channelPicker('TITLEBAR END', _titleEnd, (c) => setState(() => _titleEnd = c)),
              _channelPicker('LCD / PLAYLIST BG', _screenBg, (c) => setState(() => _screenBg = c)),
              _channelPicker('LCD DIGITS', _displayDigits, (c) => setState(() => _displayDigits = c)),
              _channelPicker('ACTIVE TRACK', _trackActive, (c) => setState(() => _trackActive = c)),

              const SizedBox(height: 6),

              // Wallpaper & Zip Import/Export Row
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  RetroBevelButton(
                    label: _wallpaperPath == null ? '+ WALLPAPER' : 'CHANGE BG',
                    theme: hostTheme,
                    onTap: _pickWallpaper,
                  ),
                  if (_wallpaperPath != null)
                    RetroBevelButton(
                      label: 'CLEAR BG',
                      theme: hostTheme,
                      onTap: () => setState(() {
                        _wallpaperPath = null;
                        _statusMsg = 'Wallpaper cleared';
                      }),
                    ),
                  RetroBevelButton(
                    label: 'IMPORT .ZIP',
                    theme: hostTheme,
                    onTap: _importZip,
                  ),
                  RetroBevelButton(
                    label: 'EXPORT .ZIP',
                    theme: hostTheme,
                    onTap: _exportZip,
                  ),
                  if (!hostTheme.isBuiltIn && widget.onThemeDeleted != null)
                    RetroBevelButton(
                      label: 'DELETE SKIN',
                      theme: hostTheme,
                      onTap: () {
                        widget.onThemeDeleted!(hostTheme);
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),

              if (_statusMsg.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  _statusMsg,
                  style: TextStyle(
                    color: hostTheme.buttonText,
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                ),
              ],

              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  RetroBevelButton(
                    label: 'CANCEL',
                    theme: hostTheme,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  RetroBevelButton(
                    label: 'SAVE & APPLY',
                    theme: hostTheme,
                    onTap: _saveAndApply,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
