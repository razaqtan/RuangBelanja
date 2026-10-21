import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import '../widgets/product_card.dart';
import 'product_detail_page.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final ProductService _service = ProductService();
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Product>> _productsFuture;
  String _query = '';
  String _selectedCategory = 'Semua';
  bool _showFavoritesOnly = false;
  final Set<int> _favoriteIds = {};

  @override
  void initState() {
    super.initState();
    _productsFuture = _service.fetchProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() => _productsFuture = _service.fetchProducts());
  }

  void _toggleFavorite(Product product) {
    setState(() {
      if (!_favoriteIds.add(product.id)) _favoriteIds.remove(product.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<Product>>(
          future: _productsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingView();
            }
            if (snapshot.hasError) {
              return _ErrorView(
                message: snapshot.error.toString(),
                onRetry: _reload,
              );
            }

            final products = snapshot.data ?? const <Product>[];
            if (products.isEmpty) return _EmptyView(onRetry: _reload);

            final categories =
                products.map((product) => product.category).toSet().toList()
                  ..sort();
            final visibleProducts = products.where((product) {
              final matchesQuery =
                  product.title.toLowerCase().contains(_query.toLowerCase()) ||
                  product.brand.toLowerCase().contains(_query.toLowerCase());
              final matchesCategory =
                  _selectedCategory == 'Semua' ||
                  product.category == _selectedCategory;
              final matchesFavorite =
                  !_showFavoritesOnly || _favoriteIds.contains(product.id);
              return matchesQuery && matchesCategory && matchesFavorite;
            }).toList();

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  sliver: SliverToBoxAdapter(child: _buildHeader()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                  sliver: SliverToBoxAdapter(child: _buildSearch()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: _buildCategorySelector(categories),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
                  sliver: SliverToBoxAdapter(
                    child: _buildSectionHeading(visibleProducts.length),
                  ),
                ),
                if (visibleProducts.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'Produk tidak ditemukan. Coba kata kunci atau kategori lain.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    sliver: SliverGrid.builder(
                      itemCount: visibleProducts.length,
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 250,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 268,
                          ),
                      itemBuilder: (context, index) {
                        final product = visibleProducts[index];
                        return ProductCard(
                          product: product,
                          isFavorite: _favoriteIds.contains(product.id),
                          onFavoritePressed: () => _toggleFavorite(product),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ProductDetailPage(product: product),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.local_mall_outlined,
                    color: Color(0xFF167C68),
                    size: 19,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'RUANGBELANJA',
                    style: TextStyle(
                      color: const Color(0xFF18332F).withValues(alpha: 0.72),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Temukan\npilihanmu.',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 7),
              Text('Produk menarik, dikurasi untuk harimu.'),
            ],
          ),
        ),
        IconButton(
          onPressed: () =>
              setState(() => _showFavoritesOnly = !_showFavoritesOnly),
          tooltip: _showFavoritesOnly
              ? 'Tampilkan semua produk'
              : 'Lihat favorit',
          style: IconButton.styleFrom(
            backgroundColor: _showFavoritesOnly
                ? const Color(0xFFE7764A).withValues(alpha: 0.12)
                : Colors.white,
            fixedSize: const Size(46, 46),
          ),
          icon: Icon(
            _showFavoritesOnly ? Icons.favorite : Icons.favorite_border,
            color: const Color(0xFFE7764A),
          ),
        ),
      ],
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _query = value.trim()),
      decoration: InputDecoration(
        hintText: 'Cari nama atau merek produk',
        prefixIcon: const Icon(Icons.search, color: Color(0xFF68716D)),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close),
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildCategorySelector(List<String> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jelajahi kategori',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 11),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _categoryChip('Semua', 'Semua'),
              ...categories.map(
                (category) => _categoryChip(
                  category,
                  _capitalize(category.replaceAll('-', ' ')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryChip(String value, String label) {
    final isSelected = _selectedCategory == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _selectedCategory = value),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF56625C),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF167C68),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        padding: const EdgeInsets.symmetric(horizontal: 5),
      ),
    );
  }

  Widget _buildSectionHeading(int count) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _showFavoritesOnly ? 'Produk favorit' : 'Pilihan hari ini',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Text(
          '$count produk',
          style: const TextStyle(
            color: Color(0xFF79827D),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  static String _capitalize(String value) => value
      .split(' ')
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Memuat pilihan produk...'),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: Color(0xFFE7764A),
              size: 38,
            ),
            const SizedBox(height: 14),
            Text(
              'Belum bisa memuat produk',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Periksa koneksi internet lalu coba lagi.\n$message',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Belum ada produk untuk ditampilkan.'),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Muat ulang'),
          ),
        ],
      ),
    );
  }
}
