import 'dart:convert';
import 'package:flutter/material.dart';

// Mini Katalog Uygulaması - tek dosya sürümü (ekstra paket yok)

// ============================================================
// MODEL + JSON SİMÜLASYONU
// ============================================================
const _icons = <String, IconData>{
  'headphones': Icons.headphones,
  'watch': Icons.watch,
  'laptop': Icons.laptop_mac,
  'phone': Icons.smartphone,
  'shirt': Icons.checkroom,
  'shoe': Icons.directions_walk,
  'book': Icons.menu_book,
  'coffee': Icons.coffee,
};

const _colors = <String, Color>{
  'Elektronik': Colors.indigo,
  'Giyim': Colors.teal,
  'Yaşam': Colors.deepOrange,
};

class Product {
  final int id, discount;
  final String title, category, description, icon;
  final double price, rating;

  const Product({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.icon,
    required this.price,
    required this.rating,
    this.discount = 0,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        title: j['title'],
        category: j['category'],
        description: j['description'],
        icon: j['icon'],
        price: (j['price'] as num).toDouble(),
        rating: (j['rating'] as num).toDouble(),
        discount: j['discount'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'description': description,
        'icon': icon,
        'price': price,
        'rating': rating,
        'discount': discount,
      };

  IconData get iconData => _icons[icon] ?? Icons.shopping_bag;
  Color get color => _colors[category] ?? Colors.blueGrey;
  double get finalPrice => price * (100 - discount) / 100;

  LinearGradient get gradient => LinearGradient(
        colors: [color, color.withOpacity(0.55)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  // Aynı id'li ürünler aynı ürün sayılır (sepet ve favoriler için gerekli)
  @override
  bool operator ==(Object other) => other is Product && other.id == id;

  @override
  int get hashCode => id;
}

String tl(double v) => '₺${v.toStringAsFixed(2).replaceAll('.', ',')}';

// JSON simülasyonu (gerçek API yerine)
const _json = r'''
[
 {"id":1,"title":"Kablosuz Kulaklık","category":"Elektronik","price":1499.90,"rating":4.6,"icon":"headphones","discount":20,"description":"Aktif gürültü engelleme, 30 saat pil ömrü ve hızlı şarj desteği sunan kablosuz kulaklık."},
 {"id":2,"title":"Akıllı Saat","category":"Elektronik","price":2299.00,"rating":4.4,"icon":"watch","discount":0,"description":"Nabız, uyku ve adım takibi yapan, 7 gün pil ömrüne sahip su geçirmez akıllı saat."},
 {"id":3,"title":"Ultrabook Laptop","category":"Elektronik","price":32999.00,"rating":4.8,"icon":"laptop","discount":10,"description":"14 inç ekran, 16 GB RAM ve 512 GB SSD ile günlük işler ve yazılım geliştirme için ideal."},
 {"id":4,"title":"Akıllı Telefon","category":"Elektronik","price":18499.00,"rating":4.5,"icon":"phone","discount":0,"description":"Yüksek çözünürlüklü kamera ve gün boyu dayanan bataryaya sahip amiral gemisi telefon."},
 {"id":5,"title":"Pamuklu Sweatshirt","category":"Giyim","price":699.00,"rating":4.2,"icon":"shirt","discount":15,"description":"Yüzde yüz pamuk, içi yumuşak tüylü, mevsim geçişleri için rahat kesim sweatshirt."},
 {"id":6,"title":"Koşu Ayakkabısı","category":"Giyim","price":1899.00,"rating":4.7,"icon":"shoe","discount":0,"description":"Hafif taban, nefes alan kumaş ve darbe emici yapı ile uzun mesafe koşular için tasarlandı."},
 {"id":7,"title":"Flutter Kitabı","category":"Yaşam","price":349.50,"rating":4.9,"icon":"book","discount":20,"description":"Sıfırdan ileri seviyeye mobil uygulama geliştirmeyi örneklerle anlatan başucu kitabı."},
 {"id":8,"title":"Kahve Makinesi","category":"Yaşam","price":1249.00,"rating":4.3,"icon":"coffee","discount":0,"description":"Zaman ayarlı, 1.2 litre kapasiteli, sıcak tutma özellikli filtre kahve makinesi."}
]
''';

/// Ağ gecikmesini simüle eder; FutureBuilder ile kullanılır.
Future<List<Product>> fetchProducts() async {
  await Future.delayed(const Duration(milliseconds: 1200));
  return (jsonDecode(_json) as List).map((e) => Product.fromJson(e)).toList();
}

// ============================================================
// STATE (sepet, favoriler, tema)
// ============================================================
class AppState extends ChangeNotifier {
  final Map<Product, int> cart = {};
  final Set<Product> favorites = {};
  ThemeMode themeMode = ThemeMode.light;

  int get cartCount => cart.values.fold(0, (a, b) => a + b);
  double get total =>
      cart.entries.fold(0.0, (s, e) => s + e.key.finalPrice * e.value);

  void add(Product p, [int qty = 1]) {
    cart.update(p, (v) => v + qty, ifAbsent: () => qty);
    notifyListeners();
  }

  void change(Product p, int delta) {
    final q = (cart[p] ?? 0) + delta;
    q <= 0 ? cart.remove(p) : cart[p] = q;
    notifyListeners();
  }

  void clear() {
    cart.clear();
    notifyListeners();
  }

  void toggleFav(Product p) {
    if (!favorites.remove(p)) favorites.add(p);
    notifyListeners();
  }

  void toggleTheme() {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }
}

/// Provider paketi olmadan state'i widget ağacına dağıtır.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

// ============================================================
// ÜRÜN KARTI
// ============================================================
/// Ürünleri 2 sütunlu sliver grid olarak dizer.
Widget productSliverGrid(int count, IndexedWidgetBuilder builder) {
  return SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.75,
      ),
      itemCount: count,
      itemBuilder: builder,
    ),
  );
}

class ProductCard extends StatelessWidget {
  final Product product;
  final bool hero; // Aynı ekranda çift Hero tag olmasın diye kapatılabilir
  const ProductCard(this.product, {super.key, this.hero = true});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = product;

    final visual = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(gradient: p.gradient),
      child: Icon(p.iconData, size: 56, color: Colors.white),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/detail', arguments: p),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: hero ? Hero(tag: 'p${p.id}', child: visual) : visual,
                  ),
                  if (p.discount > 0)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('%${p.discount}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: IconButton(
                      onPressed: () => app.toggleFav(p),
                      icon: Icon(
                        app.favorites.contains(p)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(tl(p.finalPrice),
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary)),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      app.add(p);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(
                          content: Text('${p.title} sepete eklendi'),
                          duration: const Duration(seconds: 1),
                        ));
                    },
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ANA SAYFA
// ============================================================
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _future = fetchProducts(); // FutureBuilder için tek sefer yüklenir
  String _query = '', _cat = 'Tümü';

  static const _cats = {
    'Tümü': Icons.apps,
    'Elektronik': Icons.devices,
    'Giyim': Icons.checkroom,
    'Yaşam': Icons.local_cafe,
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Mini Katalog',
                style: TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                tooltip: 'Tema',
                onPressed: app.toggleTheme,
                icon: Icon(app.themeMode == ThemeMode.dark
                    ? Icons.light_mode
                    : Icons.dark_mode),
              ),
            ],
          ),
          SliverToBoxAdapter(child: _header(context)),
          FutureBuilder<List<Product>>(
            future: _future,
            builder: (context, snap) {
              // Yükleniyor: iskelet kartlar
              if (!snap.hasData) {
                return productSliverGrid(
                  6,
                  (_, __) => Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                );
              }
              final list = snap.data!
                  .where((p) =>
                      (_cat == 'Tümü' || p.category == _cat) &&
                      p.title.toLowerCase().contains(_query.toLowerCase()))
                  .toList();
              if (list.isEmpty) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text('Ürün bulunamadı 😕')),
                );
              }
              return productSliverGrid(list.length, (_, i) => ProductCard(list[i]));
            },
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(colors: [scheme.primary, scheme.tertiary]),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text("Yeni sezon\n%20'ye varan indirim",
                    style: TextStyle(
                        color: scheme.onPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ),
              Icon(Icons.local_offer, size: 48, color: scheme.onPrimary),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Ürün ara...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            children: [
              for (final e in _cats.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(e.value, size: 18),
                    label: Text(e.key),
                    selected: _cat == e.key,
                    onSelected: (_) => setState(() => _cat = e.key),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// FAVORİLER SAYFASI
// ============================================================
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final favs = AppScope.of(context).favorites.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorilerim')),
      body: favs.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.favorite_border, size: 64),
                  SizedBox(height: 12),
                  Text('Henüz favori ürünün yok'),
                ],
              ),
            )
          : CustomScrollView(
              slivers: [
                productSliverGrid(
                  favs.length,
                  (_, i) => ProductCard(favs[i], hero: false),
                ),
              ],
            ),
    );
  }
}

// ============================================================
// DETAY SAYFASI
// ============================================================
class DetailPage extends StatefulWidget {
  const DetailPage({super.key});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    // Route Arguments ile gelen ürün
    final p = ModalRoute.of(context)!.settings.arguments as Product;
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => app.toggleFav(p),
            icon: Icon(app.favorites.contains(p)
                ? Icons.favorite
                : Icons.favorite_border),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 320,
            child: Hero(
              tag: 'p${p.id}',
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(gradient: p.gradient),
                child: Icon(p.iconData, size: 120, color: Colors.white),
              ),
            ),
          ),
          // Yukarı taşan yuvarlak köşeli panel
          Positioned.fill(
            top: 290,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Row(
                    children: [
                      Chip(label: Text(p.category)),
                      const Spacer(),
                      const Icon(Icons.star, color: Colors.amber, size: 20),
                      Text(' ${p.rating}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(p.title,
                      style: text.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(tl(p.finalPrice),
                          style: text.headlineSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.bold)),
                      if (p.discount > 0) ...[
                        const SizedBox(width: 8),
                        Text(tl(p.price),
                            style: const TextStyle(
                                decoration: TextDecoration.lineThrough,
                                color: Colors.grey)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(p.description, style: text.bodyLarge),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconButton.outlined(
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                icon: const Icon(Icons.remove),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text('$_qty', style: text.titleLarge),
              ),
              IconButton.outlined(
                onPressed: () => setState(() => _qty++),
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    app.add(p, _qty);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$_qty adet sepete eklendi')),
                    );
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(tl(p.finalPrice * _qty)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SEPET SAYFASI
// ============================================================
class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = app.cart.entries.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sepetim'),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: 'Sepeti temizle',
              onPressed: app.clear,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.remove_shopping_cart_outlined, size: 64),
                  SizedBox(height: 12),
                  Text('Sepetin boş'),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final Product p = items[i].key;
                      final qty = items[i].value;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: p.color,
                            child: Icon(p.iconData, color: Colors.white),
                          ),
                          title: Text(p.title),
                          subtitle: Text(tl(p.finalPrice * qty)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () => app.change(p, -1),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('$qty'),
                              IconButton(
                                onPressed: () => app.change(p, 1),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Toplam: ${tl(app.total)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                        ),
                        FilledButton(
                          onPressed: () {
                            app.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Sipariş alındı (simülasyon)')),
                            );
                          },
                          child: const Text('Siparişi Tamamla'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ============================================================
// UYGULAMA + ALT MENÜ
// ============================================================
void main() => runApp(const MiniKatalogApp());

class MiniKatalogApp extends StatefulWidget {
  const MiniKatalogApp({super.key});

  @override
  State<MiniKatalogApp> createState() => _MiniKatalogAppState();
}

class _MiniKatalogAppState extends State<MiniKatalogApp> {
  final _state = AppState();

  ThemeData _theme(Brightness b) => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: b,
      );

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: ListenableBuilder(
        listenable: _state,
        builder: (_, __) => MaterialApp(
          title: 'Mini Katalog',
          debugShowCheckedModeBanner: false,
          themeMode: _state.themeMode,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          routes: {
            '/': (_) => const MainShell(),
            '/detail': (_) => const DetailPage(),
          },
        ),
      ),
    );
  }
}

/// Alt menülü ana iskelet: Katalog / Favoriler / Sepet
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  static const _pages = [HomePage(), FavoritesPage(), CartPage()];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Katalog',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: app.favorites.isNotEmpty,
              label: Text('${app.favorites.length}'),
              child: const Icon(Icons.favorite_border),
            ),
            selectedIcon: const Icon(Icons.favorite),
            label: 'Favoriler',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: app.cartCount > 0,
              label: Text('${app.cartCount}'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: const Icon(Icons.shopping_cart),
            label: 'Sepet',
          ),
        ],
      ),
    );
  }
}

 