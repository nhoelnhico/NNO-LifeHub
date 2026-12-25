import 'dart:collection';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

enum AsciiRenderStyle {
  matrixAscii,
  halftoneDither,
  edgeCutout,
}

class AsciiCutoutConfig {
  const AsciiCutoutConfig({
    this.columns = 42,
    this.cutoutEnabled = true,
    this.cutoutThreshold = 46,
    this.drawOutline = true,
    this.invert = false,
    this.style = AsciiRenderStyle.matrixAscii,
  });

  final int columns;
  final bool cutoutEnabled;
  final int cutoutThreshold;
  final bool drawOutline;
  final bool invert;
  final AsciiRenderStyle style;
}

class AsciiCutoutResult {
  const AsciiCutoutResult({
    required this.asciiArt,
    required this.columns,
    required this.rows,
    required this.foregroundRatio,
  });

  final String asciiArt;
  final int columns;
  final int rows;
  final double foregroundRatio;
}

/// On-device Photo -> Subject Cutout -> Readable Matrix ASCII / 1-Bit Halftone Engine.
/// Runs inside a background Dart Isolate so the UI remains 60fps while displaying
/// an ASCII skeleton frame.
class AsciiCutoutEngine {
  static Future<AsciiCutoutResult> convertBytes(
    Uint8List imageBytes, {
    AsciiCutoutConfig config = const AsciiCutoutConfig(),
  }) {
    return Isolate.run(() => _processSync(imageBytes, config));
  }

  static AsciiCutoutResult _processSync(
    Uint8List bytes,
    AsciiCutoutConfig config,
  ) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('Unable to decode selected image.');
    }

    final cols = config.columns.clamp(24, 60);
    // Monospace cells are roughly 2x taller than wide -> compensate by 0.48
    final rawRows = ((decoded.height / decoded.width) * cols * 0.48).round();
    final rows = rawRows.clamp(12, 34);

    final resized = img.copyResize(
      decoded,
      width: cols,
      height: rows,
      interpolation: img.Interpolation.average,
    );

    // Step 1: Build foreground cutout mask
    final isForeground = List<bool>.filled(cols * rows, true);

    if (config.cutoutEnabled) {
      _computeCutoutMask(resized, isForeground, config.cutoutThreshold);
    }

    // Step 2: Compute luminance per pixel & auto-contrast stretch across foreground
    final luma = List<double>.filled(cols * rows, 0.0);
    double minLuma = 255.0;
    double maxLuma = 0.0;
    int fgCount = 0;

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final idx = y * cols + x;
        final p = resized.getPixel(x, y);
        final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        luma[idx] = lum;
        if (isForeground[idx]) {
          fgCount++;
          if (lum < minLuma) minLuma = lum;
          if (lum > maxLuma) maxLuma = lum;
        }
      }
    }

    // Fallback: if cutout removed almost everything (<5%), keep full image
    if (fgCount < (cols * rows * 0.05).round()) {
      for (int i = 0; i < isForeground.length; i++) {
        isForeground[i] = true;
      }
      fgCount = cols * rows;
      minLuma = 255.0;
      maxLuma = 0.0;
      for (final v in luma) {
        if (v < minLuma) minLuma = v;
        if (v > maxLuma) maxLuma = v;
      }
    }

    final span = math.max(1.0, maxLuma - minLuma);

    // Step 3: Crop empty outer padding around the cutout so it stays compact & centered!
    int minX = cols - 1;
    int maxX = 0;
    int minY = rows - 1;
    int maxY = 0;
    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        if (isForeground[y * cols + x]) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    // Keep 1 cell margin for cutout outline if requested
    final pad = config.drawOutline && config.cutoutEnabled ? 1 : 0;
    minX = math.max(0, minX - pad);
    maxX = math.min(cols - 1, maxX + pad);
    minY = math.max(0, minY - pad);
    maxY = math.min(rows - 1, maxY + pad);

    // Curated pure-ASCII shading ramps
    const asciiRamp = '.:-=+*#%@';
    const bayer4 = <List<int>>[
      <int>[0, 8, 2, 10],
      <int>[12, 4, 14, 6],
      <int>[3, 11, 1, 9],
      <int>[15, 7, 13, 5],
    ];

    final outLines = <String>[];
    for (int y = minY; y <= maxY; y++) {
      final buf = StringBuffer();
      for (int x = minX; x <= maxX; x++) {
        final idx = y * cols + x;
        if (!isForeground[idx]) {
          if (config.drawOutline &&
              config.cutoutEnabled &&
              _hasForegroundNeighbor(isForeground, cols, rows, x, y)) {
            buf.write('.');
          } else {
            buf.write(' ');
          }
          continue;
        }

        double norm = ((luma[idx] - minLuma) / span).clamp(0.0, 1.0);
        if (config.invert) {
          norm = 1.0 - norm;
        }

        switch (config.style) {
          case AsciiRenderStyle.matrixAscii:
            final charIdx =
                (norm * (asciiRamp.length - 1)).round().clamp(0, asciiRamp.length - 1);
            buf.write(asciiRamp[charIdx]);
          case AsciiRenderStyle.halftoneDither:
            // Reference 1 & 3 inspired 1-bit stipple halftone dithering!
            final bayerThreshold = (bayer4[y % 4][x % 4] + 0.5) / 16.0;
            if (norm > bayerThreshold + 0.25) {
              buf.write('#');
            } else if (norm > bayerThreshold) {
              buf.write('x');
            } else if (norm > bayerThreshold - 0.18) {
              buf.write('+');
            } else {
              buf.write(':');
            }
          case AsciiRenderStyle.edgeCutout:
            final gx = _lumaAt(luma, cols, rows, x + 1, y) -
                _lumaAt(luma, cols, rows, x - 1, y);
            final gy = _lumaAt(luma, cols, rows, x, y + 1) -
                _lumaAt(luma, cols, rows, x, y - 1);
            final edge = math.sqrt(gx * gx + gy * gy) / 255.0;
            if (edge > 0.35) {
              buf.write('#');
            } else if (edge > 0.20) {
              buf.write('+');
            } else if (norm > 0.6) {
              buf.write(':');
            } else {
              buf.write('.');
            }
        }
      }
      outLines.add(buf.toString());
    }

    return AsciiCutoutResult(
      asciiArt: outLines.join('\n'),
      columns: maxX - minX + 1,
      rows: maxY - minY + 1,
      foregroundRatio: fgCount / (cols * rows),
    );
  }

  /// Border flood-fill cutout extraction:
  /// 1) Respects existing alpha transparency if present (PNG stickers).
  /// 2) Samples corner/edge background clusters and floods inward to strip
  ///    uniform backgrounds (white studio product shots, solid backdrops, etc.).
  static void _computeCutoutMask(
    img.Image image,
    List<bool> isForeground,
    int threshold,
  ) {
    final w = image.width;
    final h = image.height;
    final visited = List<bool>.filled(w * h, false);
    final queue = Queue<int>();

    // Check if image already has significant transparency
    int transparentPixels = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (image.getPixel(x, y).a < 128) {
          transparentPixels++;
          isForeground[y * w + x] = false;
        }
      }
    }
    if (transparentPixels > (w * h * 0.08).round()) {
      return;
    }

    // Collect reference corner colors
    final corners = <img.Pixel>[
      image.getPixel(0, 0),
      image.getPixel(w - 1, 0),
      image.getPixel(0, h - 1),
      image.getPixel(w - 1, h - 1),
    ];

    double avgR = 0, avgG = 0, avgB = 0;
    for (final c in corners) {
      avgR += c.r;
      avgG += c.g;
      avgB += c.b;
    }
    avgR /= corners.length;
    avgG /= corners.length;
    avgB /= corners.length;

    bool matchesBackground(img.Pixel p, img.Pixel? neighbor) {
      final dCorner = _rgbDist(p.r.toDouble(), p.g.toDouble(), p.b.toDouble(), avgR, avgG, avgB);
      if (dCorner <= threshold) return true;
      for (final c in corners) {
        if (_rgbDist(
              p.r.toDouble(),
              p.g.toDouble(),
              p.b.toDouble(),
              c.r.toDouble(),
              c.g.toDouble(),
              c.b.toDouble(),
            ) <=
            threshold * 0.85) {
          return true;
        }
      }
      if (neighbor != null) {
        final dStep = _rgbDist(
          p.r.toDouble(),
          p.g.toDouble(),
          p.b.toDouble(),
          neighbor.r.toDouble(),
          neighbor.g.toDouble(),
          neighbor.b.toDouble(),
        );
        if (dStep <= threshold * 0.35 && dCorner <= threshold * 1.45) {
          return true;
        }
      }
      return false;
    }

    void trySeed(int x, int y) {
      final idx = y * w + x;
      if (visited[idx]) return;
      final p = image.getPixel(x, y);
      if (matchesBackground(p, null)) {
        visited[idx] = true;
        isForeground[idx] = false;
        queue.add(idx);
      }
    }

    for (int x = 0; x < w; x++) {
      trySeed(x, 0);
      trySeed(x, h - 1);
    }
    for (int y = 0; y < h; y++) {
      trySeed(0, y);
      trySeed(w - 1, y);
    }

    const dirs = <List<int>>[
      <int>[1, 0],
      <int>[-1, 0],
      <int>[0, 1],
      <int>[0, -1],
    ];

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      final cx = current % w;
      final cy = current ~/ w;
      final cp = image.getPixel(cx, cy);

      for (final d in dirs) {
        final nx = cx + d[0];
        final ny = cy + d[1];
        if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
        final nIdx = ny * w + nx;
        if (visited[nIdx]) continue;
        final np = image.getPixel(nx, ny);
        if (matchesBackground(np, cp)) {
          visited[nIdx] = true;
          isForeground[nIdx] = false;
          queue.add(nIdx);
        }
      }
    }
  }

  static bool _hasForegroundNeighbor(
    List<bool> fg,
    int w,
    int h,
    int x,
    int y,
  ) {
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) continue;
        final nx = x + dx;
        final ny = y + dy;
        if (nx >= 0 && nx < w && ny >= 0 && ny < h && fg[ny * w + nx]) {
          return true;
        }
      }
    }
    return false;
  }

  static double _lumaAt(List<double> luma, int w, int h, int x, int y) {
    final cx = x.clamp(0, w - 1);
    final cy = y.clamp(0, h - 1);
    return luma[cy * w + cx];
  }

  static double _rgbDist(
    double r1,
    double g1,
    double b1,
    double r2,
    double g2,
    double b2,
  ) {
    final dr = r1 - r2;
    final dg = g1 - g2;
    final db = b1 - b2;
    return math.sqrt(dr * dr + dg * dg + db * db);
  }
}
