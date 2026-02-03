import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_shaders/flutter_shaders.dart';

class ShaderScrollPage extends StatefulWidget {
  const ShaderScrollPage({super.key});

  @override
  State<ShaderScrollPage> createState() => _ShaderScrollPageState();
}

class _ShaderScrollPageState extends State<ShaderScrollPage> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;

  final List<String> _images = const [
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=1200',
    'https://images.unsplash.com/photo-1469474968028-56623f02e42e?w=1200',
    'https://images.unsplash.com/photo-1447752875215-b2761acb3c5d?w=1200',
    'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?w=1200',
    'https://images.unsplash.com/photo-1433086966358-54859d0ed716?w=1200',
    'https://images.unsplash.com/photo-1501785888041-af3ef285b470?w=1200',
    'https://images.unsplash.com/photo-1472214103451-9374bd1c798e?w=1200',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    if (maxExtent > 0) {
      setState(() {
        _scrollOffset = (_scrollController.offset / maxExtent).clamp(0.0, 1.0);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: _ShaderDistortionWrapper(
        scrollOffset: _scrollOffset,
        distortionZone: 0.08,
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.only(top: 100),
          physics: const BouncingScrollPhysics(),
          itemCount: _images.length,
          itemBuilder: (context, index) {
            return _FullScreenImageCard(imageUrl: _images[index]);
          },
        ),
      ),
    );
  }
}

class _FullScreenImageCard extends StatelessWidget {
  final String imageUrl;

  const _FullScreenImageCard({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      width: screenWidth,
      margin: const EdgeInsets.only(bottom: 4),
      child: Image.network(
        imageUrl,
        fit: BoxFit.fitWidth,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 200,
            color: Colors.grey.shade900,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                    : null,
                color: Colors.white54,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 200,
            color: Colors.grey.shade800,
            child: const Center(
              child: Icon(Icons.landscape, size: 60, color: Colors.white38),
            ),
          );
        },
      ),
    );
  }
}

class _ShaderDistortionWrapper extends StatelessWidget {
  final Widget child;
  final double scrollOffset;
  final double distortionZone;

  const _ShaderDistortionWrapper({
    required this.child,
    required this.scrollOffset,
    this.distortionZone = 0.25,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderBuilder(assetKey: 'shaders/scroll_distortion.frag', (
      context,
      shader,
      _,
    ) {
      return AnimatedSampler((ui.Image image, Size size, Canvas canvas) {
        shader.setFloat(0, size.width);
        shader.setFloat(1, size.height);
        shader.setFloat(2, scrollOffset);
        shader.setFloat(3, distortionZone);

        shader.setImageSampler(0, image);

        final paint = Paint()..shader = shader;
        canvas.drawRect(Offset.zero & size, paint);
      }, child: child);
    });
  }
}
