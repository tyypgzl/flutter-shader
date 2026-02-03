# Flutter Scroll Shader — Blur + Stretch Efekti

Tam ekran görsellerin bulunduğu bir ListView'de, ekranın alt kısmına doğru **blur + stretch (uzama)** efekti uygulayan shader projesi.

## 📂 Proje Yapısı

```
scroll_shader_project/
├── assets/
│   └── shaders/
│       └── scroll_distortion.frag   ← GLSL fragment shader
├── lib/
│   ├── main.dart                    ← flutter_shaders paketi ile (AnimatedSampler)
│   └── main_imagefilter.dart        ← Saf Flutter ile (ImageFilter.shader — Impeller gerekli)
└── pubspec.yaml
```

## 🚀 Kurulum

### 1. Dosyaları projenize kopyalayın

- `assets/shaders/scroll_distortion.frag` → Projenizin `assets/shaders/` klasörüne
- `lib/main.dart` veya `lib/main_imagefilter.dart` → Tercih ettiğiniz versiyonu `lib/` içine

### 2. pubspec.yaml'a ekleyin

```yaml
flutter:
  shaders:
    - assets/shaders/scroll_distortion.frag

dependencies:
  flutter_shaders: ^0.1.3   # Sadece main.dart versiyonu için gerekli
```

### 3. Çalıştırın

```bash
flutter pub get
flutter run
```

## 🎨 İki Farklı Yaklaşım

| Dosya | Yöntem | Gereksinim |
|-------|--------|------------|
| `main.dart` | `flutter_shaders` + `AnimatedSampler` | `flutter_shaders: ^0.1.3` paketi |
| `main_imagefilter.dart` | `ImageFilter.shader()` | **Impeller** rendering engine |

### Hangisini seçmeliyim?

- **iOS** → `main_imagefilter.dart` (Impeller varsayılan olarak açık)
- **Android** → `main.dart` (Impeller henüz stabil değilse)
- **Her iki platform** → `main.dart` (daha güvenli)

## ⚙️ Shader Parametreleri

Shader şu uniform'ları bekliyor:

| Index | Uniform | Açıklama |
|-------|---------|----------|
| 0 | `iResolution.x` | Ekran genişliği (px) |
| 1 | `iResolution.y` | Ekran yüksekliği (px) |
| 2 | `iScrollOffset` | Scroll pozisyonu (0.0 — 1.0 arası normalize) |
| 3 | `iDistortionZone` | Efekt bölgesi oranı (ör. 0.22 = alt %22) |
| sampler 0 | `iTexture` | Child widget'ın snapshot'ı |

## 🔧 Özelleştirme

### Efekt alanını değiştirmek
`distortionZone` değerini artırıp azaltarak efekt alanını ayarlayın:
```dart
// main.dart içinde
distortionZone: 0.30,  // Alt %30'u etkiler
```

### Blur yoğunluğunu ayarlamak
Shader dosyasında (`scroll_distortion.frag`):
```glsl
// Bu satırdaki 12.0 çarpanını artırıp azaltın
float blurRadius = progress * progress * 12.0 / iResolution.y;

// Sample sayısını artırmak daha güçlü blur verir (performansa dikkat)
const int SAMPLES = 9;  // 9 → 12 daha güçlü blur
```

### Stretch miktarını ayarlamak
```glsl
// 0.15 çarpanını artırıp azaltın
float stretchAmount = progress * progress * 0.15 * (1.0 + iScrollOffset * 0.5);
```

### Kendi görsellerinizi kullanmak
`_images` listesini local asset'lerle değiştirin:
```dart
final List<String> _images = const [
  'assets/images/photo1.jpg',
  'assets/images/photo2.jpg',
  // ...
];

// Ve Image.network yerine Image.asset kullanın
```

## 📱 Uyumluluk

- Flutter 3.16+ önerilir (shader desteği)
- iOS: Impeller varsayılan (shader tam destek)
- Android: Impeller opsiyonel, `flutter_shaders` paketi ile sorunsuz
- Web: Fragment shader desteği sınırlı
