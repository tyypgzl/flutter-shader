import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_shaders/flutter_shaders.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scroll Shader Effect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const ShaderScrollPage(),
    );
  }
}

// ─────────────────────────────────────────────
//  Ana Sayfa — Tam ekran görsellerle ListView
// ─────────────────────────────────────────────
class ShaderScrollPage extends StatefulWidget {
  const ShaderScrollPage({super.key});

  @override
  State<ShaderScrollPage> createState() => _ShaderScrollPageState();
}

class _ShaderScrollPageState extends State<ShaderScrollPage> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;

  // Örnek görseller — kendi asset'lerinizle değiştirin
  // Burada network görseller kullanıyoruz demo amaçlı
  final List<String> _images = const [
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=1200',
    'https://images.unsplash.com/photo-1469474968028-56623f02e42e?w=1200',
    'https://images.unsplash.com/photo-1447752875215-b2761acb3c5d?w=1200',
    'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?w=1200',
    'https://images.unsplash.com/photo-1433086966358-54859d0ed716?w=1200',
    'https://images.unsplash.com/photo-1501785888041-af3ef285b470?w=1200',
    'https://images.unsplash.com/photo-1472214103451-9374bd1c798e?w=1200',
    'https://images.unsplash.com/photo-1465056836900-8f1e9c1c1a40?w=1200',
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
      body: ShaderDistortionWrapper(
        scrollOffset: _scrollOffset,
        distortionZone: 0.22, // Alt %22'lik alan etkilenecek
        child: ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.zero,
          physics: const BouncingScrollPhysics(),
          itemCount: _images.length,
          itemBuilder: (context, index) {
            return _FullScreenImageCard(
              imageUrl: _images[index],
              index: index,
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Tam ekran görsel kartı
// ─────────────────────────────────────────────
class _FullScreenImageCard extends StatelessWidget {
  final String imageUrl;
  final int index;

  const _FullScreenImageCard({
    required this.imageUrl,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.85,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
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
                  color: HSLColor.fromAHSL(
                    1.0,
                    (index * 47.0) % 360,
                    0.6,
                    0.3,
                  ).toColor(),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.landscape, size: 80, color: Colors.white38),
                        const SizedBox(height: 12),
                        Text(
                          'Görsel ${index + 1}',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            // Alt gradient overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 120,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
              ),
            ),
            // Başlık
            Positioned(
              bottom: 24,
              left: 24,
              child: Text(
                'Görsel ${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      blurRadius: 10,
                      color: Colors.black54,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Shader Distortion Wrapper
//  — child widget'ı snapshot alıp shader'a veriyor
// ─────────────────────────────────────────────
class ShaderDistortionWrapper extends StatelessWidget {
  final Widget child;
  final double scrollOffset;
  final double distortionZone;

  const ShaderDistortionWrapper({
    super.key,
    required this.child,
    required this.scrollOffset,
    this.distortionZone = 0.25,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderBuilder(
      assetKey: 'assets/shaders/scroll_distortion.frag',
      (context, shader, _) {
        return AnimatedSampler(
          (ui.Image image, Size size, Canvas canvas) {
            // Uniform'ları ayarla
            shader.setFloat(0, size.width);    // iResolution.x
            shader.setFloat(1, size.height);   // iResolution.y
            shader.setFloat(2, scrollOffset);  // iScrollOffset
            shader.setFloat(3, distortionZone); // iDistortionZone

            // Texture (child snapshot) — sampler index 0
            shader.setImageSampler(0, image);

            final paint = Paint()..shader = shader;
            canvas.drawRect(Offset.zero & size, paint);
          },
          child: child,
        );
      },
    );
  }
}
