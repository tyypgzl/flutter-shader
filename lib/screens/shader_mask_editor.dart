import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

enum EffectType { blur, mosaic }

class DrawingPoint {
  final Offset offset;
  final Paint paint;
  final EffectType type;
  DrawingPoint(this.offset, this.paint, this.type);
}

class ShaderMaskEditor extends StatefulWidget {
  const ShaderMaskEditor({super.key});

  @override
  State<ShaderMaskEditor> createState() => _ShaderMaskEditorState();
}

class _ShaderMaskEditorState extends State<ShaderMaskEditor> {
  ui.Image? _image;
  ui.FragmentProgram? _mosaicProgram;
  ui.FragmentProgram? _blurProgram;

  List<DrawingPoint?> points = [];
  EffectType _selectedType = EffectType.blur;
  double _strokeWidth = 40.0;

  final double _mosaicDensity = 50.0;
  final double _blurRadius = 5.0;

  @override
  void initState() {
    super.initState();
    _initResources();
  }

  Future<void> _initResources() async {
    final image = await _loadImageFromUrl('https://picsum.photos/800/1200');

    final mosaicProgram = await ui.FragmentProgram.fromAsset(
      'shaders/mosaic.frag',
    );
    final blurProgram = await ui.FragmentProgram.fromAsset('shaders/blur.frag');

    setState(() {
      _image = image;
      _mosaicProgram = mosaicProgram;
      _blurProgram = blurProgram;
    });
  }

  Future<ui.Image> _loadImageFromUrl(String url) async {
    final completer = Completer<ui.Image>();
    final stream = NetworkImage(url).resolve(ImageConfiguration.empty);
    stream.addListener(
      ImageStreamListener((info, _) => completer.complete(info.image)),
    );
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    if (_image == null || _mosaicProgram == null || _blurProgram == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Shader Blur & Mozaik"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => points.clear()),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onPanUpdate: (details) {
                    RenderBox? renderBox =
                        context.findRenderObject() as RenderBox?;
                    if (renderBox != null) {
                      final localPos = details.localPosition;
                      setState(() {
                        points.add(
                          DrawingPoint(
                            localPos,
                            Paint()
                              ..strokeCap = StrokeCap.round
                              ..strokeJoin = StrokeJoin.round
                              ..strokeWidth = _strokeWidth,
                            _selectedType,
                          ),
                        );
                      });
                    }
                  },
                  onPanEnd: (details) => points.add(null),
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _ShaderEditorPainter(
                      image: _image!,
                      points: points,
                      mosaicProgram: _mosaicProgram!,
                      blurProgram: _blurProgram!,
                      mosaicDensity: _mosaicDensity,
                      blurRadius: _blurRadius,
                    ),
                  ),
                );
              },
            ),
          ),
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      color: Colors.grey[850],
      padding: const EdgeInsets.all(10),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _btn("Blur", EffectType.blur),
                const SizedBox(width: 10),
                _btn("Mozaik", EffectType.mosaic),
              ],
            ),
            Slider(
              value: _strokeWidth,
              min: 10,
              max: 100,
              label: "Fırça: ${_strokeWidth.toInt()}",
              onChanged: (v) => setState(() => _strokeWidth = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _btn(String txt, EffectType type) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: _selectedType == type ? Colors.blue : Colors.grey,
        foregroundColor: Colors.white,
      ),
      onPressed: () => setState(() => _selectedType = type),
      child: Text(txt),
    );
  }
}

class _ShaderEditorPainter extends CustomPainter {
  final ui.Image image;
  final List<DrawingPoint?> points;
  final ui.FragmentProgram mosaicProgram;
  final ui.FragmentProgram blurProgram;
  final double mosaicDensity;
  final double blurRadius;

  _ShaderEditorPainter({
    required this.image,
    required this.points,
    required this.mosaicProgram,
    required this.blurProgram,
    required this.mosaicDensity,
    required this.blurRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final srcSize = Size(image.width.toDouble(), image.height.toDouble());
    final fittedSizes = applyBoxFit(BoxFit.contain, srcSize, size);
    final destinationSize = fittedSizes.destination;

    final double dx = (size.width - destinationSize.width) / 2;
    final double dy = (size.height - destinationSize.height) / 2;

    canvas.translate(dx, dy);

    double scale = destinationSize.width / srcSize.width;
    canvas.scale(scale);

    canvas.drawImage(image, Offset.zero, Paint());

    _paintShaderLayer(canvas, srcSize, EffectType.blur, dx, dy, scale);
    _paintShaderLayer(canvas, srcSize, EffectType.mosaic, dx, dy, scale);
  }

  void _paintShaderLayer(
    Canvas canvas,
    Size imgSize,
    EffectType type,
    double dx,
    double dy,
    double scale,
  ) {
    final hasPointsForType = points.any((p) => p != null && p.type == type);
    if (!hasPointsForType) return;

    canvas.saveLayer(
      Rect.fromLTWH(0, 0, imgSize.width, imgSize.height),
      Paint(),
    );

    Offset screenToImage(Offset screenOffset) {
      return Offset(
        (screenOffset.dx - dx) / scale,
        (screenOffset.dy - dy) / scale,
      );
    }

    for (int i = 0; i < points.length; i++) {
      final currentPoint = points[i];
      if (currentPoint == null || currentPoint.type != type) continue;

      final nextPoint = (i + 1 < points.length) ? points[i + 1] : null;
      final scaledStrokeWidth = currentPoint.paint.strokeWidth / scale;

      if (nextPoint != null && nextPoint.type == type) {
        final maskPaint = Paint()
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke
          ..strokeWidth = scaledStrokeWidth;

        canvas.drawLine(
          screenToImage(currentPoint.offset),
          screenToImage(nextPoint.offset),
          maskPaint,
        );
      } else {
        final maskPaint = Paint()..style = PaintingStyle.fill;

        canvas.drawCircle(
          screenToImage(currentPoint.offset),
          scaledStrokeWidth / 2,
          maskPaint,
        );
      }
    }

    final paint = Paint()..blendMode = BlendMode.srcIn;

    if (type == EffectType.mosaic) {
      final shader = mosaicProgram.fragmentShader();
      shader.setFloat(0, imgSize.width);
      shader.setFloat(1, imgSize.height);
      shader.setFloat(2, mosaicDensity);
      shader.setImageSampler(0, image);
      paint.shader = shader;
    } else {
      final shader = blurProgram.fragmentShader();
      shader.setFloat(0, imgSize.width);
      shader.setFloat(1, imgSize.height);
      shader.setFloat(2, blurRadius);
      shader.setImageSampler(0, image);
      paint.shader = shader;
    }

    canvas.drawRect(Rect.fromLTWH(0, 0, imgSize.width, imgSize.height), paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShaderEditorPainter oldDelegate) => true;
}
