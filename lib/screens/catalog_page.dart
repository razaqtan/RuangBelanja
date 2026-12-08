import 'dart:async';

import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../utils/currency_formatter.dart';
import '../widgets/product_card.dart';
import 'product_detail_page.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    this.productService,
    this.currentUser,
    this.favoriteIds,
    this.favoriteProducts,
    this.onToggleFavorite,
    this.onRemindProduct,
    this.onAddToCart,
    this.onBuyNow,
    this.onAccountPressed,
    this.onProductsLoaded,
    super.key,
  });

  final ProductService? productService;
  final AuthUser? currentUser;
  final Set<int>? favoriteIds;
  final List<Product>? favoriteProducts;
  final Future<bool> Function(Product product)? onToggleFavorite;
  final Future<void> Function(Product product)? onRemindProduct;
  final Future<void> Function(Product product)? onAddToCart;
  final Future<void> Function(Product product)? onBuyNow;
  final VoidCallback? onAccountPressed;
  final void Function(List<Product> products)? onProductsLoaded;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  static const int _pageSize = 20;

  late final ProductService _service;
  final TextEditingController _searchController = TextEditingController();

  final Set<int> _localFavoriteIds = {};
  List<Product> _products = const [];
  List<String> _categories = const [];
  int _total = 0;
  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  String _query = '';
  String _selectedCategory = 'Semua';
  bool _showFavoritesOnly = false;
  ProductSortOption _sortOption = ProductSortOption.defaultOrder;

  Timer? _searchDebounce;
  int _requestToken = 0;

  Set<int> get _effectiveFavoriteIds =>
      widget.favoriteIds ?? _localFavoriteIds;

  @override
  void initState() {
    super.initState();
    _service = widget.productService ?? ProductService();
    _loadCategories();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final fetched = await _service.fetchCategories();
      if (!mounted) return;
      setState(() => _categories = fetched);
    } catch (_) {
      // Fall back to categories extracted from loaded products.
    }
  }

  Future<void> _loadInitial() async {
    final token = ++_requestToken;
    setState(() {
      _isLoadingInitial = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.fetchProductsPage(
        limit: _pageSize,
        skip: 0,
        query: _query,
        category: _selectedCategory,
      );
      if (!mounted || token != _requestToken) return;
      setState(() {
        _products = result.products;
        _total = result.total;
        _isLoadingInitial = false;
      });
      if (_categories.isEmpty) {
        _loadCategories();
      }
      widget.onProductsLoaded?.call(result.products);
    } catch (error) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _isLoadingInitial = false;
        _errorMessage = error.toString();
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _products.length >= _total) return;

    final token = _requestToken;
    setState(() => _isLoadingMore = true);

    try {
      final result = await _service.fetchProductsPage(
        limit: _pageSize,
        skip: _products.length,
        query: _query,
        category: _selectedCategory,
      );
      if (!mounted || token != _requestToken) return;
      final existingIds = _products.map((item) => item.id).toSet();
      final appended = [
        ..._products,
        ...result.products.where((item) => !existingIds.contains(item.id)),
      ];
      setState(() {
        _products = appended;
        _total = result.total;
        _isLoadingMore = false;
      });
      widget.onProductsLoaded?.call(appended);
    } catch (error) {
      if (!mounted || token != _requestToken) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat produk berikutnya: $error')),
      );
    }
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    setState(() => _query = trimmed);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), _loadInitial);
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    _loadInitial();
  }

  void _selectCategory(String category) {
    if (_selectedCategory == category) return;
    setState(() => _selectedCategory = category);
    _loadInitial();
  }

  Future<bool> _handleToggleFavorite(Product product) async {
    if (widget.onToggleFavorite != null) {
      return widget.onToggleFavorite!(product);
    }
    setState(() {
      if (!_localFavoriteIds.add(product.id)) {
        _localFavoriteIds.remove(product.id);
      }
    });
    return _localFavoriteIds.contains(product.id);
  }

  List<String> _availableCategories() {
    if (_categories.isNotEmpty) return _categories;
    return _products.map((product) => product.category).toSet().toList()..sort();
  }

  List<Product> _computeVisibleProducts() {
    final Iterable<Product> source;
    if (_showFavoritesOnly && widget.favoriteProducts != null) {
      source = widget.favoriteProducts!.where((product) {
        final lowerQuery = _query.toLowerCase();
        final matchesQuery =
            _query.isEmpty ||
            product.title.toLowerCase().contains(lowerQuery) ||
            product.brand.toLowerCase().contains(lowerQuery);
        final matchesCategory =
            _selectedCategory == 'Semua' ||
            product.category == _selectedCategory;
        return matchesQuery && matchesCategory;
      });
    } else if (_showFavoritesOnly) {
      source = _products.where(
        (product) => _effectiveFavoriteIds.contains(product.id),
      );
    } else {
      source = _products;
    }

    return sortProducts(source.toList(), _sortOption);
  }

  Product? _findHighlightPromo() {
    if (_products.isEmpty) return null;
    final sorted = sortProducts(_products, ProductSortOption.biggestDiscount);
    return sorted.first;
  }

  void _openProductDetail(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailPage(
          product: product,
          heroTagPrefix: 'catalog',
          isFavorite: _effectiveFavoriteIds.contains(product.id),
          onToggleFavorite: _handleToggleFavorite,
          onRemindPressed: widget.onRemindProduct,
          onAddToCart: widget.onAddToCart,
          onBuyNow: widget.onBuyNow,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleProducts = _computeVisibleProducts();
    final categories = _availableCategories();
    final highlightPromo = _findHighlightPromo();
    final showPromoBanner =
        !_isLoadingInitial &&
        _errorMessage == null &&
        highlightPromo != null &&
        _query.isEmpty &&
        _selectedCategory == 'Semua' &&
        !_showFavoritesOnly;

    final canLoadMore =
        !_isLoadingInitial &&
        _errorMessage == null &&
        !_showFavoritesOnly &&
        _products.length < _total;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadInitial,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              sliver: SliverToBoxAdapter(child: _buildHeader()),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(child: _buildSearch()),
            ),
            if (showPromoBanner)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: _PromoBanner(
                    product: highlightPromo,
                    onTap: () => _openProductDetail(highlightPromo),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _buildCategorySelector(categories),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              sliver: SliverToBoxAdapter(
                child: _buildSectionHeading(visibleProducts.length),
              ),
            ),
            if (_isLoadingInitial)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _LoadingView(),
              )
            else if (_errorMessage != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ErrorView(
                  message: _errorMessage!,
                  onRetry: _loadInitial,
                ),
              )
            else if (visibleProducts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyFilterView(
                  hasFilter:
                      _query.isNotEmpty ||
                      _selectedCategory != 'Semua' ||
                      _showFavoritesOnly,
                  onRetry: _loadInitial,
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                sliver: SliverGrid.builder(
                  itemCount: visibleProducts.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 250,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 304,
                  ),
                  itemBuilder: (context, index) {
                    final product = visibleProducts[index];
                    return ProductCard(
                      product: product,
                      heroTagPrefix: 'catalog',
                      isFavorite: _effectiveFavoriteIds.contains(product.id),
                      onFavoritePressed: () => _handleToggleFavorite(product),
                      onAddToCart: widget.onAddToCart == null
                          ? null
                          : () => widget.onAddToCart!(product),
                      onTap: () => _openProductDetail(product),
                    );
                  },
                ),
              ),
              if (canLoadMore)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: OutlinedButton.icon(
                        onPressed: _isLoadingMore ? null : _loadMore,
                        icon: _isLoadingMore
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.expand_more),
                        label: Text(
                          _isLoadingMore
                              ? 'Memuat produk...'
                              : 'Muat lebih banyak (${_products.length}/$_total)',
                        ),
                      ),
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final user = widget.currentUser;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF167C68).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_mall_rounded,
                    color: Color(0xFF167C68),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'RUANGBELANJA',
                    style: TextStyle(
                      color: const Color(0xFF18332F).withValues(alpha: 0.86),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (widget.onAccountPressed != null)
              InkWell(
                onTap: widget.onAccountPressed,
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE4EAE5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: user != null
                            ? const Color(0xFF167C68)
                            : const Color(0xFFE8EDE8),
                        child: user != null
                            ? Text(
                                user.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : const Icon(
                                Icons.person_outline,
                                size: 16,
                                color: Color(0xFF18332F),
                              ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        user != null ? user.name.split(' ').first : 'Masuk',
                        style: const TextStyle(
                          color: Color(0xFF18332F),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () =>
                  setState(() => _showFavoritesOnly = !_showFavoritesOnly),
              tooltip: _showFavoritesOnly
                  ? 'Tampilkan semua produk'
                  : 'Filter favorit di katalog',
              style: IconButton.styleFrom(
                backgroundColor: _showFavoritesOnly
                    ? const Color(0xFFE7764A).withValues(alpha: 0.14)
                    : Colors.white,
                side: const BorderSide(color: Color(0xFFE4EAE5)),
                fixedSize: const Size(42, 42),
              ),
              icon: Icon(
                _showFavoritesOnly ? Icons.favorite : Icons.favorite_border,
                color: const Color(0xFFE7764A),
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Temukan\npilihanmu.',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text('Produk pilihan dengan harga Rupiah transparan.'),
      ],
    );
  }

  Widget _buildSearch() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6EBE7)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0818332F),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Cari nama atau merek produk',
          prefixIcon: const Icon(Icons.search, color: Color(0xFF68716D)),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  onPressed: _clearSearch,
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.close),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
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
        onSelected: (_) => _selectCategory(value),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF56625C),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF167C68),
        side: BorderSide(
          color: isSelected ? const Color(0xFF167C68) : const Color(0xFFE6EBE7),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 7),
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
        PopupMenuButton<ProductSortOption>(
          initialValue: _sortOption,
          tooltip: 'Urutkan produk',
          onSelected: (option) => setState(() => _sortOption = option),
          itemBuilder: (context) => ProductSortOption.values
              .map(
                (option) => PopupMenuItem<ProductSortOption>(
                  value: option,
                  child: Row(
                    children: [
                      Icon(
                        option == _sortOption
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        size: 16,
                        color: option == _sortOption
                            ? const Color(0xFF167C68)
                            : const Color(0xFF79827D),
                      ),
                      const SizedBox(width: 8),
                      Text(option.label),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE6EBE7)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sort, size: 15, color: Color(0xFF167C68)),
                const SizedBox(width: 5),
                Text(
                  _sortOption == ProductSortOption.defaultOrder
                      ? 'Urutkan'
                      : _sortOption.label,
                  style: const TextStyle(
                    color: Color(0xFF18332F),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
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

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF167C68), Color(0xFF0E5346)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7764A),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'PROMO TERBAIK -${product.discountPercentage.round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kini ${CurrencyFormatter.formatIdrFromUsd(product.discountedPrice)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ColoredBox(
                  color: Colors.white,
                  child: Image.network(
                    product.thumbnail,
                    width: 66,
                    height: 66,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 66,
                      height: 66,
                      child: Icon(Icons.local_offer_outlined),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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

class _EmptyFilterView extends StatelessWidget {
  const _EmptyFilterView({required this.hasFilter, required this.onRetry});

  final bool hasFilter;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasFilter
                  ? 'Produk tidak ditemukan. Coba kata kunci atau kategori lain.'
                  : 'Belum ada produk untuk ditampilkan.',
              textAlign: TextAlign.center,
            ),
            if (!hasFilter) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
