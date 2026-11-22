import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/order_flow_controller.dart';
import '../state/store_config_service.dart';
import '../utils/locale_name.dart';
import '../utils/money.dart';
import '../utils/scan_actions.dart';
import 'product_image.dart';

/// The selling side of the till: a search box that always stays on screen
/// (scan or type a barcode and press Enter to add it, or type a name to
/// filter), and a collapsible product panel with category chips and a grid
/// of tap-to-add cards.
class ProductCatalog extends StatefulWidget {
  /// True when the parent gives this widget all the height it can use (wide
  /// screens); otherwise the open panel is a fixed-height strip.
  final bool fill;
  final bool initiallyExpanded;

  const ProductCatalog({
    super.key,
    this.fill = true,
    this.initiallyExpanded = true,
  });

  @override
  State<ProductCatalog> createState() => _ProductCatalogState();
}

class _ProductCatalogState extends State<ProductCatalog> {
  static const _pageSize = 60;

  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _chipScroll = ScrollController();
  final Map<int?, GlobalKey> _chipKeys = {};
  Timer? _debounce;

  late bool _expanded = widget.initiallyExpanded;
  List<Category> _categories = [];
  int? _categoryId;
  final List<Product> _products = [];
  int _page = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _failed = false;
  // Bumped on every new query so a slow, older reply cannot overwrite a newer one.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
      _reload();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    _chipScroll.dispose();
    super.dispose();
  }

  int? get _storeId => authService.sessionStoreId ?? storeConfigService.storeId;

  Future<void> _loadCategories() async {
    final storeId = _storeId;
    if (storeId == null) return;
    try {
      final list = await context.read<ApiClient>().getCategories(
          storeId: storeId,
          token: authService.isLoggedIn ? authService.token : null);
      if (mounted) setState(() => _categories = list);
    } catch (_) {
      // The grid still works without chips.
    }
  }

  Future<void> _reload() async {
    final gen = ++_generation;
    setState(() {
      _products.clear();
      _page = 0;
      _hasMore = false;
      _failed = false;
    });
    await _loadPage(gen);
  }

  Future<void> _loadPage(int gen) async {
    final storeId = _storeId;
    if (storeId == null) return;
    setState(() => _loading = true);
    final api = context.read<ApiClient>();
    final token = authService.isLoggedIn ? authService.token : null;
    final q = _search.text.trim();
    try {
      final result = q.isNotEmpty
          ? await api.searchProducts(
              q: q, storeId: storeId, page: _page, size: _pageSize, token: token)
          : await api.getProducts(
              storeId: storeId,
              page: _page,
              size: _pageSize,
              token: token,
              categoryId: _categoryId);
      if (!mounted || gen != _generation) return;
      setState(() {
        _products.addAll(result.products);
        _hasMore = result.hasMore;
      });
    } catch (_) {
      if (mounted && gen == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && gen == _generation) setState(() => _loading = false);
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients || _loading || !_hasMore) return;
    if (_scroll.position.extentAfter < 400) {
      _page++;
      _loadPage(_generation);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
    setState(() {}); // shows or hides the clear button
  }

  /// Enter: a long digit string is a barcode (a scanner types it and presses
  /// Enter); anything else is just the name filter that is already applied.
  Future<void> _onSubmitted(String value) async {
    final code = value.trim();
    if (!RegExp(r'^\d{6,}$').hasMatch(code)) return;
    _search.clear();
    _debounce?.cancel();
    _reload();
    await addScannedBarcodeToCart(context, code);
  }

  void _pickCategory(int? id) {
    if (_categoryId == id) return;
    setState(() => _categoryId = id);
    _search.clear();
    _reload();
  }

  Future<void> _add(Product p) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    final name = localeName(p.name, localeService.locale.languageCode);
    final flow = context.read<OrderFlowController>();
    final before = flow.cart.length;
    final qtyBefore = flow.cart.fold<double>(0, (a, i) => a + i.quantity);
    await flow.addProduct(p, askWeight: (x) => askWeightFor(context, x));
    final qtyAfter = flow.cart.fold<double>(0, (a, i) => a + i.quantity);
    if (!mounted || (flow.cart.length == before && qtyAfter == qtyBefore)) {
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${l10n.toastAdded}: $name'),
        duration: const Duration(milliseconds: 900),
        behavior: SnackBarBehavior.floating,
        width: 320,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    final panel = Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.inventory_2_outlined, size: 20, color: scheme.primary),
                  const SizedBox(width: 8),
                  Text(l10n.catalogProducts,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(width: 6),
                  if (_products.isNotEmpty)
                    Text('(${_products.length}${_hasMore ? '+' : ''})',
                        style: TextStyle(
                            color: scheme.primary, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                      color: scheme.outline),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(),
            _chips(l10n),
            if (widget.fill)
              Expanded(child: _grid(l10n))
            else
              SizedBox(height: 300, child: _grid(l10n)),
          ],
        ],
      ),
    );

    return Column(
      mainAxisSize: widget.fill ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The fixed search row: never scrolls away.
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: _onSearchChanged,
                  onSubmitted: _onSubmitted,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l10n.catalogSearchHint,
                    isDense: true,
                    prefixIcon: const Icon(Icons.qr_code_scanner),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _search.clear();
                              _reload();
                              setState(() {});
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(l10n.catalogCamera),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44)),
                onPressed: () => openCameraAndAddToCart(context),
              ),
            ],
          ),
        ),
        if (widget.fill)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: panel,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: panel,
          ),
      ],
    );
  }

  /// Moves the category bar by [dx] pixels (clamped), for the arrow buttons
  /// and the mouse wheel.
  void _nudgeChips(double dx) {
    if (!_chipScroll.hasClients) return;
    final pos = _chipScroll.position;
    _chipScroll.animateTo(
      (pos.pixels + dx).clamp(0.0, pos.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Widget _chips(AppLocalizations l10n) {
    final lang = localeService.locale.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    Widget chip(int? id, String label) {
      final selected = id == null
          ? _categoryId == null && _search.text.isEmpty
          : _categoryId == id;
      return Padding(
        key: _chipKeys.putIfAbsent(id, GlobalKey.new),
        padding: const EdgeInsetsDirectional.only(end: 6),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: true,
          checkmarkColor: scheme.onPrimary,
          selectedColor: scheme.primary,
          backgroundColor: scheme.surface,
          side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant),
          labelStyle: TextStyle(
            color: selected ? scheme.onPrimary : scheme.onSurface,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
          onSelected: (_) {
            _pickCategory(id);
            // Bring the chosen chip fully into view.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final ctx = _chipKeys[id]?.currentContext;
              if (ctx != null) {
                Scrollable.ensureVisible(ctx,
                    duration: const Duration(milliseconds: 220),
                    alignment: 0.5);
              }
            });
          },
        ),
      );
    }

    Widget arrow(IconData icon, double dx) => IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(icon),
          onPressed: () => _nudgeChips(dx),
        );

    // The visual left arrow moves toward the start in English and toward the
    // end in Arabic.
    final sign = rtl ? 1.0 : -1.0;
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          arrow(Icons.chevron_left, 260 * sign),
          Expanded(
            child: Listener(
              // The mouse wheel scrolls the bar sideways.
              onPointerSignal: (e) {
                if (e is PointerScrollEvent && _chipScroll.hasClients) {
                  final pos = _chipScroll.position;
                  _chipScroll.jumpTo((pos.pixels + e.scrollDelta.dy)
                      .clamp(0.0, pos.maxScrollExtent));
                }
              },
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                  },
                  scrollbars: false,
                ),
                child: ListView(
                  controller: _chipScroll,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    chip(null, l10n.catalogAll),
                    for (final c in _categories)
                      chip(c.id, localeName(c.name, lang)),
                  ],
                ),
              ),
            ),
          ),
          arrow(Icons.chevron_right, -260 * sign),
        ],
      ),
    );
  }

  Widget _grid(AppLocalizations l10n) {
    if (_products.isEmpty) {
      return Center(
        child: _loading
            ? const CircularProgressIndicator()
            : Text(_failed ? l10n.catalogOutOfReach : l10n.catalogNothing,
                style: TextStyle(color: Theme.of(context).colorScheme.outline)),
      );
    }
    final currency = context.watch<StoreConfigService>().storeCurrency;
    final flow = context.watch<OrderFlowController>();
    final inCart = {for (final c in flow.cart) c.productId: c.quantity};
    return GridView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 170,
        mainAxisExtent: 214,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _products.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, i) {
        if (i >= _products.length) {
          return const Center(child: CircularProgressIndicator());
        }
        final p = _products[i];
        return _ProductCard(
          product: p,
          currency: currency,
          qtyInCart: inCart[p.id] ?? 0,
          onAdd: p.active ? () => _add(p) : null,
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final String? currency;
  final double qtyInCart;
  final VoidCallback? onAdd;

  const _ProductCard({
    required this.product,
    required this.currency,
    required this.qtyInCart,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lang = localeService.locale.languageCode;
    final enabled = onAdd != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onAdd,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ProductImage(
                          imageResourceId: product.imageResourceId,
                          label: localeName(product.name, lang),
                          fit: BoxFit.contain,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      if (qtyInCart > 0)
                        PositionedDirectional(
                          top: 0,
                          end: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [
                                BoxShadow(blurRadius: 3, color: Colors.black26)
                              ],
                            ),
                            child: Text(
                              qtyInCart == qtyInCart.roundToDouble()
                                  ? '${qtyInCart.round()}'
                                  : qtyInCart.toStringAsFixed(2),
                              style: TextStyle(
                                  color: scheme.onPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 36,
                  child: Text(
                    localeName(product.name, lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13, height: 1.25),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatMoney(product.price, currency),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: scheme.primary),
                      ),
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: enabled ? scheme.primary : scheme.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        product.soldByWeight ? Icons.scale_outlined : Icons.add,
                        size: 18,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
