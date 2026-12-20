import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import '../models/retro_theme.dart';

class ThemeRepository {
  Future<Directory> _storageDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/themes');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _themesFile() async {
    final dir = await _storageDir();
    return File('${dir.path}/custom_themes.json');
  }

  Future<File> _activeIdFile() async {
    final dir = await _storageDir();
    return File('${dir.path}/active_theme_id.txt');
  }

  Future<List<RetroTheme>> loadCustomThemes() async {
    try {
      final file = await _themesFile();
      if (!await file.exists()) return [];
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().map((item) => RetroTheme.fromJson(item)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCustomThemes(List<RetroTheme> themes) async {
    final file = await _themesFile();
    final customOnly = themes.where((t) => !t.isBuiltIn).map((t) => t.toJson()).toList();
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(customOnly));
  }

  Future<String?> loadActiveThemeId() async {
    try {
      final file = await _activeIdFile();
      if (!await file.exists()) return null;
      return (await file.readAsString()).trim();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveThemeId(String id) async {
    final file = await _activeIdFile();
    await file.writeAsString(id);
  }

  Future<String?> copyWallpaperToStorage(String sourcePath, String themeId) async {
    final src = File(sourcePath);
    if (!await src.exists()) return null;
    final dir = await _storageDir();
    final ext = sourcePath.contains('.') ? sourcePath.split('.').last.toLowerCase() : 'png';
    final dest = File('${dir.path}/wallpaper_${themeId}.$ext');
    await src.copy(dest.path);
    return dest.path;
  }

  Future<File> exportThemeZip(RetroTheme theme, String targetDirectory) async {
    final archive = Archive();
    final map = theme.toJson();
    if (theme.wallpaperPath != null && await File(theme.wallpaperPath!).exists()) {
      final wpFile = File(theme.wallpaperPath!);
      final ext = wpFile.path.contains('.') ? wpFile.path.split('.').last.toLowerCase() : 'png';
      final wpName = 'wallpaper.$ext';
      final bytes = await wpFile.readAsBytes();
      archive.addFile(ArchiveFile(wpName, bytes.length, bytes));
      map['wallpaperArchiveFile'] = wpName;
    }
    map.remove('wallpaperPath');
    final jsonBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(map));
    archive.addFile(ArchiveFile('theme.json', jsonBytes.length, jsonBytes));
    final zipData = ZipEncoder().encode(archive);
    final safeName = theme.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_').toLowerCase();
    final outFile = File('$targetDirectory/$safeName.rdtheme.zip');
    await outFile.writeAsBytes(zipData);
    return outFile;
  }

  Future<RetroTheme?> importThemeFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return null;
    if (filePath.toLowerCase().endsWith('.json')) {
      final map = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return RetroTheme.fromJson(map).copyWith(id: DateTime.now().millisecondsSinceEpoch.toString(), isBuiltIn: false);
    }
    final bytes = await file.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    ArchiveFile? themeEntry;
    for (final entry in archive) {
      if (entry.isFile && entry.name.endsWith('theme.json')) {
        themeEntry = entry;
        break;
      }
    }
    if (themeEntry == null) return null;
    final jsonStr = utf8.decode(themeEntry.content as List<int>);
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    var theme = RetroTheme.fromJson(map).copyWith(id: newId, isBuiltIn: false);
    final wpArchiveName = map['wallpaperArchiveFile'] as String?;
    if (wpArchiveName != null) {
      for (final entry in archive) {
        if (entry.isFile && entry.name.endsWith(wpArchiveName)) {
          final dir = await _storageDir();
          final ext = wpArchiveName.contains('.') ? wpArchiveName.split('.').last : 'png';
          final wpOut = File('${dir.path}/wallpaper_${newId}.$ext');
          await wpOut.writeAsBytes(entry.content as List<int>);
          theme = theme.copyWith(wallpaperPath: wpOut.path);
          break;
        }
      }
    }
    return theme;
  }
}
