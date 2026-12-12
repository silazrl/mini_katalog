
Mini Katalog Uygulaması

Flutter ile geliştirilmiş, ürün listeleme, arama, filtreleme, favori ve sepet özelliklerine sahip basit bir mobil katalog uygulaması. Flutter Günlük Eğitim kapsamında hazırlanmıştır.

Özellikler
Ana sayfa, ürün listesi (GridView) ve ürün detay ekranı
Named Routes ve Route Arguments ile sayfalar arası veri taşıma
Model sınıfı, fromJson / toJson ve JSON simülasyonu ile veri okuma
Arama ve kategori filtresi
Sepet ve favoriler (ChangeNotifier + InheritedNotifier, ekstra paket kullanılmadan)
FutureBuilder ile yükleme durumu ve iskelet (skeleton) kartlar
Alt menü (NavigationBar), Material 3 tema ve karanlık mod
Kullanılan Flutter Sürümü
- Flutter: **3.50.2** (stable)
- Dart: **3.14.2**

Ekstra paket kullanılmamıştır, yalnızca material.dart ve dart:convert.

Çalıştırma Adımları
Flutter SDK'nın kurulu olduğundan emin ol:
bash
flutter doctor
Repoyu klonla:
bash
git clone https://github.com/silazrl/mini_katalog.git
cd mini_katalog
Bağımlılıkları yükle:
bash
flutter pub get
Android Emulator'ü başlat veya fiziksel cihazı bağla, ardından çalıştır:
bash
flutter run
Klasör Yapısı
lib/
├── main.dart                  # Uygulama, tema, rotalar, alt menü
├── models/product.dart        # Product modeli, JSON simülasyonu
├── state/app_state.dart       # Sepet, favoriler, tema durumu
├── pages/
│   ├── home_page.dart
│   ├── favorites_page.dart
│   ├── detail_page.dart
│   └── cart_page.dart
└── widgets/product_card.dart  # Ürün kartı ve grid yardımcısı
Ekran Görüntüleri
| Ana Sayfa | Ürün Listesi |
|-----------|--------------|
| ![Ana Sayfa](screenshots/home.png) | ![Ürün Listesi](screenshots/list.png) |

| Ürün Detayı | Sepet | Karanlık Mod |
|-------------|-------|--------------|
| ![Detay](screenshots/detail.png) | ![Sepet](screenshots/cart.png) | ![Karanlık Mod](screenshots/dark.png) |
Notlar

Ürün verileri eğitim amaçlı, kod içindeki bir JSON metninden okunmaktadır. Gerçek bir e-ticaret altyapısını temsil etmez.