import 'dart:io';
import 'dart:typed_data';

class ArtworkExtractor {
  static Future<Uint8List?> extractFromFile(File file) async {
    try {
      if (!await file.exists()) return null;
      final raf = await file.open(mode: FileMode.read);
      try {
        final len = await raf.length();
        if (len < 16) return null;
        final header = await raf.read(16);

        if (header.length >= 10 && header[0] == 0x49 && header[1] == 0x44 && header[2] == 0x33) {
          final tagSize = ((header[6] & 0x7f) << 21) |
              ((header[7] & 0x7f) << 14) |
              ((header[8] & 0x7f) << 7) |
              (header[9] & 0x7f);
          final maxRead = (tagSize + 10).clamp(10, len.clamp(10, 4 * 1024 * 1024));
          await raf.setPosition(10);
          final data = await raf.read(maxRead - 10);
          final apic = _parseId3v2(data, header[3]);
          if (apic != null) return apic;
          final sig = _scanImageSignature(data);
          if (sig != null) return sig;
        }

        if (header.length >= 4 && header[0] == 0x66 && header[1] == 0x4C && header[2] == 0x61 && header[3] == 0x43) {
          final flacArt = await _parseFlac(raf, len);
          if (flacArt != null) return flacArt;
        }

        if (len <= 32) {
          final scanLen = len.clamp(0, 6 * 1024 * 1024);
          await raf.setPosition(0);
          final bytes = await raf.read(scanLen);
          final mp4Art = _parseMp4Covr(bytes);
          if (mp4Art != null) return mp4Art;
        }

        return await _findFolderArtwork(file);
      } finally {
        await raf.close();
      }
    } catch (_) {
      return null;
    }
  }

  static Uint8List? _scanImageSignature(Uint8List data) {
    for (int i = 0; i + 12 < data.length; i++) {
      if (data[i] == 0xFF && data[i + 1] == 0xD8 && data[i + 2] == 0xFF) {
        return Uint8List.fromList(data.sublist(i));
      }
      if (data[i] == 0x89 && data[i + 1] == 0x50 && data[i + 2] == 0x4E && data[i + 3] == 0x47) {
        return Uint8List.fromList(data.sublist(i));
      }
    }
    return null;
  }

  static Uint8List? _parseId3v2(Uint8List data, int majorVersion) {
    int offset = 0;
    final limit = data.length;
    if (majorVersion == 2) {
      while (offset + 6 <= limit) {
        final id = String.fromCharCodes(data.sublist(offset, offset + 3));
        if (id.codeUnitAt(0) == 0) break;
        final size = (data[offset + 3] << 16) | (data[offset + 4] << 8) | data[offset + 5];
        offset += 6;
        if (size <= 0 || offset + size > limit) break;
        if (id == 'PIC' && size > 6) {
          int p = offset + 5;
          while (p < offset + size && data[p] != 0) {
            p++;
          }
          if (p + 1 < offset + size) {
            return Uint8List.fromList(data.sublist(p + 1, offset + size));
          }
        }
        offset += size;
      }
      return null;
    }

    while (offset + 10 <= limit) {
      final id = String.fromCharCodes(data.sublist(offset, offset + 4));
      if (id.codeUnitAt(0) == 0) break;
      final size = majorVersion == 4
          ? ((data[offset + 4] & 0x7f) << 21) |
              ((data[offset + 5] & 0x7f) << 14) |
              ((data[offset + 6] & 0x7f) << 7) |
              (data[offset + 7] & 0x7f)
          : (data[offset + 4] << 24) |
              (data[offset + 5] << 16) |
              (data[offset + 6] << 8) |
              data[offset + 7];
      offset += 10;
      if (size <= 0 || offset + size > limit) break;
      if (id == 'APIC' && size > 4) {
        final enc = data[offset];
        int p = offset + 1;
        while (p < offset + size && data[p] != 0) {
          p++;
        }
        p += 2;
        if (enc == 0 || enc == 3) {
          while (p < offset + size && data[p] != 0) {
            p++;
          }
          p += 1;
        } else {
          while (p + 1 < offset + size && !(data[p] == 0 && data[p + 1] == 0)) {
            p += 2;
          }
          p += 2;
        }
        if (p > offset && p < offset + size) {
          return Uint8List.fromList(data.sublist(p, offset + size));
        }
      }
      offset += size;
    }
    return null;
  }

  static Future<Uint8List?> _parseFlac(RandomAccessFile raf, int fileLen) async {
    int pos = 4;
    while (pos + 4 <= fileLen) {
      await raf.setPosition(pos);
      final hdr = await raf.read(4);
      if (hdr.length < 4) break;
      final isLast = (hdr[0] & 0x80) != 0;
      final blockType = hdr[0] & 0x7f;
      final blockLen = (hdr[1] << 16) | (hdr[2] << 8) | hdr[3];
      pos += 4;
      if (blockType == 6 && blockLen > 32 && pos + blockLen <= fileLen) {
        final b = await raf.read(blockLen);
        if (b.length < 32) return null;
        int idx = 4;
        final mimeLen = (b[idx] << 24) | (b[idx + 1] << 16) | (b[idx + 2] << 8) | b[idx + 3];
        idx += 4 + mimeLen;
        if (idx + 4 >= b.length) return null;
        final descLen = (b[idx] << 24) | (b[idx + 1] << 16) | (b[idx + 2] << 8) | b[idx + 3];
        idx += 4 + descLen + 16;
        if (idx + 4 > b.length) return null;
        final picLen = (b[idx] << 24) | (b[idx + 1] << 16) | (b[idx + 2] << 8) | b[idx + 3];
        idx += 4;
        if (picLen > 0 && idx + picLen <= b.length) {
          return Uint8List.fromList(b.sublist(idx, idx + picLen));
        }
        return null;
      }
      pos += blockLen;
      if (isLast) break;
    }
    return null;
  }

  static Uint8List? _parseMp4Covr(Uint8List b) {
    for (int i = 0; i + 16 < b.length; i++) {
      if (b[i] == 0x63 && b[i + 1] == 0x6F && b[i + 2] == 0x76 && b[i + 3] == 0x72) {
        for (int j = i + 4; j + 16 < b.length - 4; j++) {
          if (b[j + 4] == 0x64 && b[j + 5] == 0x61 && b[j + 6] == 0x74 && b[j + 7] == 0x61) {
            final atomSize = (b[j] << 24) | (b[j + 1] << 16) | (b[j + 2] << 8) | b[j + 3];
            final start = j + 16;
            final end = (j + atomSize).clamp(start, b.length);
            if (end > start) {
              return Uint8List.fromList(b.sublist(start, end));
            }
          }
        }
      }
    }
    return null;
  }

  static Future<Uint8List?> _findFolderArtwork(File audioFile) async {
    try {
      final parent = audioFile.parent;
      if (!await parent.exists()) return null;
      const candidates = [
        'cover.jpg',
        'cover.jpeg',
        'cover.png',
        'folder.jpg',
        'folder.png',
        'front.jpg',
        'front.png',
        'artwork.jpg',
        'artwork.png',
      ];
      await for (final entity in parent.list(followLinks: false)) {
        if (entity is File) {
          final lower = entity.uri.pathSegments.last.toLowerCase();
          if (candidates.contains(lower)) {
            return await entity.readAsBytes();
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
