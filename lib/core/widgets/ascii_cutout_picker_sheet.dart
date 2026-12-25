import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../ascii/ascii_art_catalog.dart';
import '../ascii/ascii_cutout_engine.dart';
import '../theme/matrix_theme.dart';
import 'ascii_skeleton.dart';
import 'crt_frame.dart';

class AsciiCutoutSelection {
  const AsciiCutoutSelection({
    required this.asciiArt,
    required this.presetId,
  });

  final String asciiArt;
  final String presetId;
}

/// Interactive Cutout-Style Matrix ASCII Art Studio:
/// 1) Pick a handcrafted cutout ASCII preset (Laptop, Phone, Headphones, etc.)
/// 2) Pick any real photo from Gallery or Camera -> runs on-device background
///    cutout matting + readable Matrix ASCII / 1-Bit Halftone conversion!
class AsciiCutoutPickerSheet extends StatefulWidget {
  const AsciiCutoutPickerSheet({
    super.key,
    required this.initialAscii,
    this.initialPresetId = 'laptop',
  });

  final String initialAscii;
  final String initialPresetId;

  static Future<AsciiCutoutSelection?> show(
    BuildContext context, {
    required String initialAscii,
    String initialPresetId = 'laptop',
  }) {
    return showModalBottomSheet<AsciiCutoutSelection>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AsciiCutoutPickerSheet(
        initialAscii: initialAscii,
        initialPresetId: initialPresetId,
      ),
    );
  }

  @override
  State<AsciiCutoutPickerSheet> createState() => _AsciiCutoutPickerSheetState();
}

class _AsciiCutoutPickerSheetState extends State<AsciiCutoutPickerSheet> {
  final ImagePicker _picker = ImagePicker();
  int _tab = 0; // 0 = Presets, 1 = Photo to Cutout ASCII
  late String _currentAscii;
  late String _selectedPresetId;

  Uint8List? _photoBytes;
  bool _isProcessing = false;
  String? _error;

  bool _cutoutEnabled = true;
  bool _drawOutline = true;
  bool _invert = false;
  double _threshold = 46;
  int _columns = 42;
  AsciiRenderStyle _style = AsciiRenderStyle.matrixAscii;

  @override
  void initState() {
    super.initState();
    _currentAscii = widget.initialAscii;
    _selectedPresetId = widget.initialPresetId;
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _photoBytes = bytes;
        _error = null;
        _selectedPresetId = 'custom_photo';
      });
      await _regenerateCutout();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'IMAGE PICK FAILED: $e');
    }
  }

  Future<void> _regenerateCutout() async {
    final bytes = _photoBytes;
    if (bytes == null) return;
    setState(() {
      _isProcessing = true;
      _error = null;
    });
    try {
      final result = await AsciiCutoutEngine.convertBytes(
        bytes,
        config: AsciiCutoutConfig(
          columns: _columns,
          cutoutEnabled: _cutoutEnabled,
          cutoutThreshold: _threshold.round(),
          drawOutline: _drawOutline,
          invert: _invert,
          style: _style,
        ),
      );
      if (!mounted) return;
      setState(() {
        _currentAscii = result.asciiArt;
        _isProcessing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _error = 'CUTOUT RENDER ERROR: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final presets = AsciiArtCatalog.presets.values.toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollCtrl) {
        return Container(
          color: mx.surface,
          child: Column(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: mx.primary,
                  border: Border(bottom: BorderSide(color: mx.borderBright, width: 1.5)),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'ASCII CUTOUT STUDIO // MATRIX RENDERER',
                        style: MatrixTypography.mono(
                          size: 11.5,
                          weight: FontWeight.w800,
                          color: mx.invertedText,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      child: Icon(Icons.close, size: 18, color: mx.invertedText),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: CrtSegmentedBar<int>(
                  selected: _tab,
                  onSelected: (v) => setState(() => _tab = v),
                  items: const <(int, String)>[
                    (0, 'CUTOUT PRESETS'),
                    (1, 'PHOTO -> CUTOUT ASCII'),
                  ],
                ),
              ),
              // Live preview viewport
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: _isProcessing
                    ? const AsciiSkeletonCard(
                        title: 'EXTRACTING CUTOUT & MATRIX ASCII...',
                        lines: 2,
                        includeAsciiViewport: true,
                      )
                    : CrtAsciiCutoutBox(
                        asciiArt: _currentAscii,
                        label: _selectedPresetId == 'custom_photo'
                            ? 'PHOTO CUTOUT'
                            : _selectedPresetId,
                        height: 175,
                      ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '! $_error',
                    style: MatrixTypography.mono(size: 10.5, color: mx.danger),
                  ),
                ),
              Expanded(
                child: _tab == 0
                    ? GridView.builder(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.15,
                        ),
                        itemCount: presets.length,
                        itemBuilder: (context, i) {
                          final preset = presets[i];
                          final active = _selectedPresetId == preset.id;
                          return InkWell(
                            onTap: () {
                              setState(() {
                                _selectedPresetId = preset.id;
                                _currentAscii = preset.art;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: active ? mx.surfaceAlt : mx.canvas,
                                border: Border.all(
                                  color: active ? mx.primaryBright : mx.border,
                                  width: active ? 1.8 : 1.1,
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Column(
                                children: <Widget>[
                                  Expanded(
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          preset.art,
                                          softWrap: false,
                                          style: MatrixTypography.mono(
                                            size: 7.5,
                                            height: 1.0,
                                            color: active
                                                ? mx.primaryBright
                                                : mx.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    preset.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: MatrixTypography.mono(
                                      size: 9.5,
                                      weight: FontWeight.w800,
                                      color: active
                                          ? mx.primaryBright
                                          : mx.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    : ListView(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.all(12),
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: CrtButton(
                                  label: 'PICK GALLERY',
                                  icon: Icons.photo_library_outlined,
                                  filled: true,
                                  onTap: () => _pickPhoto(ImageSource.gallery),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: CrtButton(
                                  label: 'TAKE PHOTO',
                                  icon: Icons.camera_alt_outlined,
                                  onTap: () => _pickPhoto(ImageSource.camera),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          CrtFrame(
                            title: 'CUTOUT & MATRIX CONTROLS',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'RENDER MODE:',
                                  style: MatrixTypography.mono(
                                    size: 10.5,
                                    color: mx.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                CrtSegmentedBar<AsciiRenderStyle>(
                                  selected: _style,
                                  onSelected: (v) {
                                    setState(() => _style = v);
                                    _regenerateCutout();
                                  },
                                  items: const <(AsciiRenderStyle, String)>[
                                    (AsciiRenderStyle.matrixAscii, 'MATRIX'),
                                    (AsciiRenderStyle.halftoneDither, '1-BIT HALFTONE'),
                                    (AsciiRenderStyle.edgeCutout, 'EDGE'),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SwitchListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'AUTO BACKGROUND CUTOUT',
                                    style: MatrixTypography.mono(size: 11.5),
                                  ),
                                  subtitle: Text(
                                    'Removes solid/studio backdrop so object floats cleanly',
                                    style: MatrixTypography.mono(
                                      size: 10,
                                      color: mx.textSecondary,
                                    ),
                                  ),
                                  value: _cutoutEnabled,
                                  onChanged: (v) {
                                    setState(() => _cutoutEnabled = v);
                                    _regenerateCutout();
                                  },
                                ),
                                if (_cutoutEnabled) ...<Widget>[
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Text(
                                        'CUTOUT SENSITIVITY',
                                        style: MatrixTypography.mono(
                                          size: 10.5,
                                          color: mx.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        '${_threshold.round()}',
                                        style: MatrixTypography.mono(
                                          size: 11,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: _threshold,
                                    min: 15,
                                    max: 115,
                                    activeColor: mx.primary,
                                    onChanged: (v) =>
                                        setState(() => _threshold = v),
                                    onChangeEnd: (_) => _regenerateCutout(),
                                  ),
                                  SwitchListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      'STICKER CUTOUT CONTOUR',
                                      style: MatrixTypography.mono(size: 11.5),
                                    ),
                                    value: _drawOutline,
                                    onChanged: (v) {
                                      setState(() => _drawOutline = v);
                                      _regenerateCutout();
                                    },
                                  ),
                                ],
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Text(
                                      'ASCII RESOLUTION (COLS)',
                                      style: MatrixTypography.mono(
                                        size: 10.5,
                                        color: mx.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '$_columns CHARS',
                                      style: MatrixTypography.mono(
                                        size: 11,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                Slider(
                                  value: _columns.toDouble(),
                                  min: 28,
                                  max: 56,
                                  divisions: 7,
                                  activeColor: mx.primary,
                                  onChanged: (v) =>
                                      setState(() => _columns = v.round()),
                                  onChangeEnd: (_) => _regenerateCutout(),
                                ),
                                SwitchListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'INVERT SHADING POLARITY',
                                    style: MatrixTypography.mono(size: 11.5),
                                  ),
                                  value: _invert,
                                  onChanged: (v) {
                                    setState(() => _invert = v);
                                    _regenerateCutout();
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                child: CrtButton(
                  label: 'APPLY CUTOUT ASCII',
                  icon: Icons.check,
                  filled: true,
                  expanded: true,
                  onTap: _isProcessing
                      ? null
                      : () => Navigator.pop(
                            context,
                            AsciiCutoutSelection(
                              asciiArt: _currentAscii,
                              presetId: _selectedPresetId,
                            ),
                          ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
