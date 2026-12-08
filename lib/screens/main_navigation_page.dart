import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../models/auth_user.dart';
import '../models/cart_item.dart';
import '../models/order_record.dart';
import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/favorite_storage_service.dart';
import '../services/notification_service.dart';
import '../services/product_service.dart';
import 'account_page.dart';
import 'cart_page.dart';
import 'catalog_page.dart';
import 'checkout_page.dart';
import 'favorites_page.dart';
import 'login_page.dart';
import 'notification_page.dart';

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({
    this.productService,
    this.favoriteStorageService,
    this.notificationService,
    this.authService,
    this.cartService,
    super.key,
  });

  final ProductService? productService;
  final FavoriteStorageService? favoriteStorageService;
  final NotificationService? notificationService;
  final AuthService? authService;
  final CartService? cartService;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  late final ProductService _productService;
  late final FavoriteStorageService _favoriteService;
  late final NotificationService _notificationService;
  late final AuthService _authService;
  late final CartService _cartService;

  int _currentIndex = 0;
  List<Product> _favorites = const [];
  List<Product> _latestCatalogProducts = const [];
  List<AppNotification> _notifications = const [];
  List<CartItem> _cartItems = const [];
  List<OrderRecord> _orders = const [];
  AuthUser? _currentUser;
  bool _notificationsEnabled = true;
  bool _isCheckingPromo = false;

  @override
  void initState() {
    super.initState();
    _productService = widget.productService ?? ProductService();
    _favoriteService =
        widget.favoriteStorageService ?? FavoriteStorageService();
    _notificationService = widget.notificationService ?? NotificationService();
    _authService = widget.authService ?? AuthService();
    _cartService = widget.cartService ?? CartService();
    _initLocalState();
  }

  Future<void> _initLocalState() async {
    final favoritesFuture = _favoriteService.loadFavorites();
    final historyFuture = _notificationService.loadHistory();
    final enabledFuture = _notificationService.isNotificationsEnabled();
    final userFuture = _authService.loadCurrentUser();
    final cartFuture = _cartService.loadCart();
    final ordersFuture = _cartService.loadOrders();

    final favorites = await favoritesFuture;
    final history = await historyFuture;
    final enabled = await enabledFuture;
    final user = await userFuture;
    final cart = await cartFuture;
    final orders = await ordersFuture;

    if (!mounted) return;
    setState(() {
      _favorites = favorites;
      _notifications = history;
      _notificationsEnabled = enabled;
      _currentUser = user;
      _cartItems = cart;
      _orders = orders;
    });

    if (enabled) {
      await _notificationService.requestPermission();
    }
  }

  Future<bool> _handleToggleFavorite(Product product) async {
    final result = await _favoriteService.toggleFavorite(product, _favorites);
    if (!mounted) return result.isAdded;

    setState(() => _favorites = result.favorites);

    if (result.isAdded && product.stock <= 10 && _notificationsEnabled) {
      final entry = await _notificationService.showLowStockNotification(
        product,
      );
      if (entry != null && mounted) {
        setState(() => _notifications = [entry, ..._notifications]);
      }
    }
    return result.isAdded;
  }

  Future<void> _handleClearFavorites() async {
    final updated = await _favoriteService.clearFavorites();
    if (!mounted) return;
    setState(() => _favorites = updated);
  }

  Future<void> _handleAddToCart(Product product) async {
    final updated = await _cartService.addToCart(product, _cartItems);
    if (!mounted) return;
    setState(() => _cartItems = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.title} ditambahkan ke keranjang.'),
        action: SnackBarAction(
          label: 'Lihat',
          onPressed: () {
            if (mounted) setState(() => _currentIndex = 2);
          },
        ),
      ),
    );
  }

  Future<void> _handleUpdateCartQuantity(int productId, int quantity) async {
    final updated = await _cartService.updateQuantity(
      productId,
      quantity,
      _cartItems,
    );
    if (!mounted) return;
    setState(() => _cartItems = updated);
  }

  Future<void> _handleRemoveCartItem(int productId) async {
    final updated = await _cartService.removeItem(productId, _cartItems);
    if (!mounted) return;
    setState(() => _cartItems = updated);
  }

  Future<void> _handleClearCart() async {
    final updated = await _cartService.clearCart();
    if (!mounted) return;
    setState(() => _cartItems = updated);
  }

  Future<AuthUser?> _openLoginPage({bool requireForCheckout = false}) async {
    final loggedInUser = await Navigator.of(context).push<AuthUser>(
      MaterialPageRoute<AuthUser>(
        builder: (_) => LoginPage(
          authService: _authService,
          requireForCheckout: requireForCheckout,
        ),
      ),
    );
    if (loggedInUser != null && mounted) {
      setState(() => _currentUser = loggedInUser);
    }
    return loggedInUser;
  }

  Future<AuthUser?> _ensureLoggedInForCheckout() async {
    if (_currentUser != null) return _currentUser;
    return _openLoginPage(requireForCheckout: true);
  }

  Future<void> _startCheckout(
    List<CartItem> items, {
    required bool clearCartOnPay,
  }) async {
    if (items.isEmpty) return;
    final user = await _ensureLoggedInForCheckout();
    if (user == null || !mounted) return;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CheckoutPage(
          user: user,
          items: items,
          onConfirmPayment: (order) async {
            final updatedOrders = await _cartService.addOrder(order, _orders);
            var updatedCart = _cartItems;
            if (clearCartOnPay) {
              updatedCart = await _cartService.clearCart();
            }
            final notifEntry = await _notificationService
                .showPaymentSuccessNotification(order);

            if (mounted) {
              setState(() {
                _orders = updatedOrders;
                _cartItems = updatedCart;
                if (notifEntry != null) {
                  _notifications = [notifEntry, ..._notifications];
                }
              });
            }
            return order;
          },
        ),
      ),
    );
  }

  Future<void> _handleBuyNow(Product product) async {
    await _startCheckout([CartItem(product: product)], clearCartOnPay: false);
  }

  Future<void> _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;
    setState(() => _currentUser = null);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Kamu telah keluar dari akun.')));
  }

  void _openAccountPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountPage(
          user: _currentUser,
          orders: _orders,
          onLoginPressed: () => _openLoginPage(),
          onLogoutPressed: _handleLogout,
        ),
      ),
    );
  }

  Future<void> _handleToggleNotificationsEnabled(bool enabled) async {
    if (enabled) {
      await _notificationService.requestPermission();
    }
    await _notificationService.setNotificationsEnabled(enabled);
    if (!mounted) return;
    setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _handleCheckBestPromo() async {
    setState(() => _isCheckingPromo = true);
    try {
      var candidates = _latestCatalogProducts;
      if (candidates.isEmpty) {
        candidates = await _productService.fetchProducts();
      }
      if (candidates.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada data produk promo.')),
        );
        return;
      }

      final sorted = sortProducts(candidates, ProductSortOption.biggestDiscount);
      final bestPromo = sorted.first;
      final entry = await _notificationService.showBestPromoNotification(
        bestPromo,
      );

      if (!mounted) return;
      if (entry != null) {
        setState(() => _notifications = [entry, ..._notifications]);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Notifikasi promo ${bestPromo.title} (-${bestPromo.discountPercentage.round()}%) dikirim.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memeriksa promo: $error')));
    } finally {
      if (mounted) {
        setState(() => _isCheckingPromo = false);
      }
    }
  }

  Future<void> _handleRemindProduct(Product product) async {
    final entry = await _notificationService.showProductReminderNotification(
      product,
    );
    if (entry != null && mounted) {
      setState(() => _notifications = [entry, ..._notifications]);
    }
  }

  Future<void> _handleMarkAllRead() async {
    final updated = await _notificationService.markAllRead(_notifications);
    if (!mounted) return;
    setState(() => _notifications = updated);
  }

  Future<void> _handleClearHistory() async {
    final updated = await _notificationService.clearHistory();
    if (!mounted) return;
    setState(() => _notifications = updated);
  }

  @override
  Widget build(BuildContext context) {
    final favoriteIds = _favorites.map((item) => item.id).toSet();
    final unreadCount = _notifications.where((item) => !item.isRead).length;
    final cartTotalQty = _cartItems.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CatalogPage(
            productService: _productService,
            currentUser: _currentUser,
            favoriteIds: favoriteIds,
            favoriteProducts: _favorites,
            onToggleFavorite: _handleToggleFavorite,
            onRemindProduct: _handleRemindProduct,
            onAddToCart: _handleAddToCart,
            onBuyNow: _handleBuyNow,
            onAccountPressed: _openAccountPage,
            onProductsLoaded: (products) => _latestCatalogProducts = products,
          ),
          FavoritesPage(
            favorites: _favorites,
            onToggleFavorite: _handleToggleFavorite,
            onClearAll: _handleClearFavorites,
            onRemindProduct: _handleRemindProduct,
            onAddToCart: _handleAddToCart,
            onBuyNow: _handleBuyNow,
            onExploreCatalog: () => setState(() => _currentIndex = 0),
          ),
          CartPage(
            items: _cartItems,
            currentUser: _currentUser,
            favoriteIds: favoriteIds,
            onUpdateQuantity: _handleUpdateCartQuantity,
            onRemoveItem: _handleRemoveCartItem,
            onClearCart: _handleClearCart,
            onCheckoutPressed: () =>
                _startCheckout(_cartItems, clearCartOnPay: true),
            onLoginPressed: () => _openLoginPage(),
            onExploreCatalog: () => setState(() => _currentIndex = 0),
            onToggleFavorite: _handleToggleFavorite,
            onRemindProduct: _handleRemindProduct,
          ),
          NotificationPage(
            notifications: _notifications,
            notificationsEnabled: _notificationsEnabled,
            isCheckingPromo: _isCheckingPromo,
            favoriteIds: favoriteIds,
            onToggleEnabled: _handleToggleNotificationsEnabled,
            onCheckBestPromo: _handleCheckBestPromo,
            onMarkAllRead: _handleMarkAllRead,
            onClearHistory: _handleClearHistory,
            onToggleFavorite: _handleToggleFavorite,
            onRemindProduct: _handleRemindProduct,
            onAddToCart: _handleAddToCart,
            onBuyNow: _handleBuyNow,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Katalog',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _favorites.isNotEmpty,
              label: Text('${_favorites.length}'),
              child: const Icon(Icons.favorite_border),
            ),
            selectedIcon: Badge(
              isLabelVisible: _favorites.isNotEmpty,
              label: Text('${_favorites.length}'),
              child: const Icon(Icons.favorite),
            ),
            label: 'Favorit',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartTotalQty > 0,
              label: Text('$cartTotalQty'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartTotalQty > 0,
              label: Text('$cartTotalQty'),
              child: const Icon(Icons.shopping_bag),
            ),
            label: 'Keranjang',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Notifikasi',
          ),
        ],
      ),
    );
  }
}
