import 'dart:convert';
import 'package:flutter/material.dart';

class RetroTheme {
  final String id;
  final String name;
  final String author;
  final bool isBuiltIn;
  final String? wallpaperPath;

  final Color backdropColor;
  final Color windowBg;
  final Color windowBorderLight;
  final Color windowBorderDark;
  final Color titleBarStart;
  final Color titleBarEnd;
  final Color titleBarText;
  final Color screenBg;
  final Color displayDigits;
  final Color trackNormal;
  final Color trackActive;
  final Color trackActiveBg;
  final Color buttonFace;
  final Color buttonText;
  final Color vizLow;
  final Color vizHigh;

  const RetroTheme({
    required this.id,
    required this.name,
    required this.author,
    this.isBuiltIn = false,
    this.wallpaperPath,
    required this.backdropColor,
    required this.windowBg,
    required this.windowBorderLight,
    required this.windowBorderDark,
    required this.titleBarStart,
    required this.titleBarEnd,
    required this.titleBarText,
    required this.screenBg,
    required this.displayDigits,
    required this.trackNormal,
    required this.trackActive,
    required this.trackActiveBg,
    required this.buttonFace,
    required this.buttonText,
    required this.vizLow,
    required this.vizHigh,
  });

  RetroTheme copyWith({
    String? id,
    String? name,
    String? author,
    bool? isBuiltIn,
    String? wallpaperPath,
    bool clearWallpaper = false,
    Color? backdropColor,
    Color? windowBg,
    Color? windowBorderLight,
    Color? windowBorderDark,
    Color? titleBarStart,
    Color? titleBarEnd,
    Color? titleBarText,
    Color? screenBg,
    Color? displayDigits,
    Color? trackNormal,
    Color? trackActive,
    Color? trackActiveBg,
    Color? buttonFace,
    Color? buttonText,
    Color? vizLow,
    Color? vizHigh,
  }) {
    return RetroTheme(
      id: id ?? this.id,
      name: name ?? this.name,
      author: author ?? this.author,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      wallpaperPath: clearWallpaper ? null : (wallpaperPath ?? this.wallpaperPath),
      backdropColor: backdropColor ?? this.backdropColor,
      windowBg: windowBg ?? this.windowBg,
      windowBorderLight: windowBorderLight ?? this.windowBorderLight,
      windowBorderDark: windowBorderDark ?? this.windowBorderDark,
      titleBarStart: titleBarStart ?? this.titleBarStart,
      titleBarEnd: titleBarEnd ?? this.titleBarEnd,
      titleBarText: titleBarText ?? this.titleBarText,
      screenBg: screenBg ?? this.screenBg,
      displayDigits: displayDigits ?? this.displayDigits,
      trackNormal: trackNormal ?? this.trackNormal,
      trackActive: trackActive ?? this.trackActive,
      trackActiveBg: trackActiveBg ?? this.trackActiveBg,
      buttonFace: buttonFace ?? this.buttonFace,
      buttonText: buttonText ?? this.buttonText,
      vizLow: vizLow ?? this.vizLow,
      vizHigh: vizHigh ?? this.vizHigh,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'author': author,
        'wallpaperPath': wallpaperPath,
        'backdropColor': backdropColor.toARGB32(),
        'windowBg': windowBg.toARGB32(),
        'windowBorderLight': windowBorderLight.toARGB32(),
        'windowBorderDark': windowBorderDark.toARGB32(),
        'titleBarStart': titleBarStart.toARGB32(),
        'titleBarEnd': titleBarEnd.toARGB32(),
        'titleBarText': titleBarText.toARGB32(),
        'screenBg': screenBg.toARGB32(),
        'displayDigits': displayDigits.toARGB32(),
        'trackNormal': trackNormal.toARGB32(),
        'trackActive': trackActive.toARGB32(),
        'trackActiveBg': trackActiveBg.toARGB32(),
        'buttonFace': buttonFace.toARGB32(),
        'buttonText': buttonText.toARGB32(),
        'vizLow': vizLow.toARGB32(),
        'vizHigh': vizHigh.toARGB32(),
      };

  factory RetroTheme.fromJson(Map<String, dynamic> map) {
    Color c(String key, int fallback) => Color((map[key] as int?) ?? fallback);
    return RetroTheme(
      id: (map['id'] as String?) ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: (map['name'] as String?) ?? 'Imported Skin',
      author: (map['author'] as String?) ?? 'Unknown',
      isBuiltIn: false,
      wallpaperPath: map['wallpaperPath'] as String?,
      backdropColor: c('backdropColor', 0xFF090A0F),
      windowBg: c('windowBg', 0xFFB8C0CC),
      windowBorderLight: c('windowBorderLight', 0xFFFFFFFF),
      windowBorderDark: c('windowBorderDark', 0xFF2B303A),
      titleBarStart: c('titleBarStart', 0xFF0A246A),
      titleBarEnd: c('titleBarEnd', 0xFFA6CAF0),
      titleBarText: c('titleBarText', 0xFFFFFFFF),
      screenBg: c('screenBg', 0xFF0B1938),
      displayDigits: c('displayDigits', 0xFF7CE8FF),
      trackNormal: c('trackNormal', 0xFFE8F1F5),
      trackActive: c('trackActive', 0xFF7CE8FF),
      trackActiveBg: c('trackActiveBg', 0x337CE8FF),
      buttonFace: c('buttonFace', 0xFFD0D7E2),
      buttonText: c('buttonText', 0xFF10141D),
      vizLow: c('vizLow', 0xFF39FF14),
      vizHigh: c('vizHigh', 0xFFFF2A85),
    );
  }

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());

  static const classicSilver = RetroTheme(
    id: 'builtin_classic_silver',
    name: 'Classic Silver 98',
    author: 'RetroDeck',
    isBuiltIn: true,
    backdropColor: Color(0xFF090A0F),
    windowBg: Color(0xFFB8C0CC),
    windowBorderLight: Color(0xFFFFFFFF),
    windowBorderDark: Color(0xFF3C434F),
    titleBarStart: Color(0xFF0A246A),
    titleBarEnd: Color(0xFF6898D8),
    titleBarText: Color(0xFFFFFFFF),
    screenBg: Color(0xFF0B1938),
    displayDigits: Color(0xFF7CE8FF),
    trackNormal: Color(0xFFE4ECF7),
    trackActive: Color(0xFF7CE8FF),
    trackActiveBg: Color(0x337CE8FF),
    buttonFace: Color(0xFFD0D7E2),
    buttonText: Color(0xFF10141D),
    vizLow: Color(0xFF7CE8FF),
    vizHigh: Color(0xFFFFFFFF),
  );

  static const cyberNeon = RetroTheme(
    id: 'builtin_cyber_neon',
    name: 'Cyber Neon 2099',
    author: 'RetroDeck',
    isBuiltIn: true,
    backdropColor: Color(0xFF070510),
    windowBg: Color(0xFF181626),
    windowBorderLight: Color(0xFF4A4373),
    windowBorderDark: Color(0xFF090812),
    titleBarStart: Color(0xFF3A0CA3),
    titleBarEnd: Color(0xFFF72585),
    titleBarText: Color(0xFFFFFFFF),
    screenBg: Color(0xFF09090D),
    displayDigits: Color(0xFFFF2A85),
    trackNormal: Color(0xFFC8C2E8),
    trackActive: Color(0xFF4CC9F0),
    trackActiveBg: Color(0x334CC9F0),
    buttonFace: Color(0xFF25213B),
    buttonText: Color(0xFFF0ECFF),
    vizLow: Color(0xFF4CC9F0),
    vizHigh: Color(0xFFF72585),
  );

  static const winampClassic = RetroTheme(
    id: 'builtin_winamp_classic',
    name: 'Bento Base 2.9',
    author: 'RetroDeck',
    isBuiltIn: true,
    backdropColor: Color(0xFF050608),
    windowBg: Color(0xFF292B36),
    windowBorderLight: Color(0xFF565A6E),
    windowBorderDark: Color(0xFF121318),
    titleBarStart: Color(0xFF1B2845),
    titleBarEnd: Color(0xFF435E8A),
    titleBarText: Color(0xFFF5D76E),
    screenBg: Color(0xFF000000),
    displayDigits: Color(0xFF39FF14),
    trackNormal: Color(0xFF39FF14),
    trackActive: Color(0xFFFFFFFF),
    trackActiveBg: Color(0xFF0A3A75),
    buttonFace: Color(0xFF3A3D4D),
    buttonText: Color(0xFFE6E8F0),
    vizLow: Color(0xFF39FF14),
    vizHigh: Color(0xFFFF3B30),
  );

  static const amberCrt = RetroTheme(
    id: 'builtin_amber_crt',
    name: 'Amber Phosphor CRT',
    author: 'RetroDeck',
    isBuiltIn: true,
    backdropColor: Color(0xFF0D0802),
    windowBg: Color(0xFF2B2115),
    windowBorderLight: Color(0xFF6B5335),
    windowBorderDark: Color(0xFF140E07),
    titleBarStart: Color(0xFF4D2C0C),
    titleBarEnd: Color(0xFFB86B14),
    titleBarText: Color(0xFFFFE5B4),
    screenBg: Color(0xFF120B03),
    displayDigits: Color(0xFFFFB000),
    trackNormal: Color(0xFFD99B26),
    trackActive: Color(0xFFFFD166),
    trackActiveBg: Color(0x33FFB000),
    buttonFace: Color(0xFF3D2E1E),
    buttonText: Color(0xFFFFD166),
    vizLow: Color(0xFFB86B14),
    vizHigh: Color(0xFFFFE5B4),
  );

  static List<RetroTheme> get defaults => [
        classicSilver,
        cyberNeon,
        winampClassic,
        amberCrt,
      ];
}
