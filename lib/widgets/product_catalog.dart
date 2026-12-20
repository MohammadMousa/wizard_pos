import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../services/local_prefs.dart';
import '../state/auth_service.dart';
import '../state/locale_service.dart';
import '../state/order_flow_controller.dart';
import '../state/store_config_service.dart';
import '../theme/brand.dart';
import '../utils/locale_name.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';
import '../utils/scan_actions.dart';
import 'product_image.dart';

/// The selling side of the till: the categories (a rail beside the products,
/// or a row above them on a narrow screen), a search box that always stays on
/// screen (scan or type a barcode, or type a name, and press Enter to add),
/// and a grid of tiles where the whole tile adds the product.
class ProductCatalog extends StatefulWidget {
  /// True when the parent gives this widget all the height it can use (wide
  /// screens); otherwise the open panel is a fixed-height strip.
  final bool fill;
  final bool initiallyExpanded;

  /// Lets the sale screen put the cursor in the search box ("/" key).
  final FocusNode? searchFocus;

  const ProductCatalog({
    super.key,
    this.searchFocus,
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
  bool _compact = _readCompact();

  static bool _readCompact() {
    try {
      return LocalPrefs.compactCatalog;
    } catch (_) {
      return false; // storage not ready (tests)
    }
  }

  void _setCompact(bool value) {
    setState(() => _compact = value);
    LocalPrefs.setCompactCatalog(value);
  }
  List<Category> _categories = [];
  int? _allCount;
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
      if (!mounted || !list.any((x) => x.productCount != null)) return;
      final all = await context.read<ApiClient>().getAllProductCount(
          storeId: storeId,
          token: authService.isLoggedIn ? authService.token : null);
      if (mounted) setState(() => _allCount = all);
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
    if (storeId == null) {
      // Nothing was asked, so this is not an empty store.
      setState(() => _failed = true);
      return;
    }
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
  /// Enter); anything else adds the first product that matches the text.
  Future<void> _onSubmitted(String value) async {
    final code = value.trim();
    if (code.isEmpty) return;
    if (RegExp(r'^\d{6,}$').hasMatch(code)) {
      _search.clear();
      _debounce?.cancel();
      _reload();
      await addScannedBarcodeToCart(context, code);
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    // Enter can beat the typing delay: make sure the list is for this text.
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      await _reload();
    }
    if (!mounted || _search.text.trim() != code || _loading) return;
    final match = _products.where((p) => p.active).firstOrNull;
    if (match == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.saleNoMatch(code))));
      return;
    }
    _search.clear();
    _reload();
    await _add(match);
  }

  void _pickCategory(int? id) {
    if (_categoryId == id) return;
    setState(() => _categoryId = id);
    _search.clear();
    _reload();
  }

  // The tile pops its count chip and the cart line lights up: no message.
  Future<void> _add(Product p) => context
      .read<OrderFlowController>()
      .addProduct(p, askWeight: (x) => askWeightFor(context, x));

  /// The category's colour: by its place in the list, so neighbours differ.
  Color _hueOf(int? categoryId) {
    final c = PosColors.of(context);
    final i = _categories.indexWhere((x) => x.id == categoryId);
    return i < 0 ? c.allHue : c.categoryHues[i % c.categoryHues.length];
  }

  /// A drawing for a product without a photo, guessed from its category name.
  IconData _glyphOf(Product p) {
    if (p.soldByWeight) return Icons.scale_outlined;
    final category =
        _categories.where((x) => x.id == p.categoryId).firstOrNull;
    final name = (category?.name.values.join(' ') ?? '').toLowerCase();
    bool has(String pattern) => RegExp(pattern).hasMatch(name);
    if (has('bever|drink|juice|water|coffee|مشروب|عصير|قهوة|مياه')) {
      return Icons.local_drink_outlined;
    }
    if (has('baker|bread|sweet|dessert|pastr|مخبوز|خبز|حلويات|معجنات')) {
      return Icons.bakery_dining_outlined;
    }
    if (has('snack|chips|biscuit|candy|chocolate|سناك|مقرمش|شوكولا|بسكويت')) {
      return Icons.cookie_outlined;
    }
    if (has('grocer|market|بقال|تموين')) return Icons.local_grocery_store_outlined;
    if (has('food|meal|sandwich|kitchen|restaurant|طعام|أطعمة|وجبات|ساندويتش')) {
      return Icons.lunch_dining_outlined;
    }
    return Icons.shopping_bag_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LayoutBuilder(builder: (context, constraints) {
      final rail = widget.fill && constraints.maxWidth >= 680;
      final sheet = _sheet(l10n, withChips: !rail);
      if (!rail) return sheet;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 152, child: _rail(l10n)),
          const SizedBox(width: 14),
          Expanded(child: sheet),
        ],
      );
    });
  }

  List<(int?, String, int?)> _categoryEntries(AppLocalizations l10n) {
    final lang = localeService.locale.languageCode;
    return [
      (null, l10n.catalogAll, _allCount),
      for (final x in _categories)
        (x.id, localeName(x.name, lang), x.productCount),
    ];
  }

  bool _isSelected(int? id) => id == null
      ? _categoryId == null && _search.text.isEmpty
      : _categoryId == id && _search.text.isEmpty;

  Widget _rail(AppLocalizations l10n) {
    final c = PosColors.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 4),
      children: [
        for (final (id, label, count) in _categoryEntries(l10n))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: _isSelected(id) ? c.plum : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _pickCategory(id),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 20,
                          decoration: BoxDecoration(
                              color: _hueOf(id),
                              borderRadius: BorderRadius.circular(4)),
                        ),
                        const SizedBox(width: 10),
                        // Never cut short: a long name takes two lines.
                        Expanded(
                          child: Text(label,
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color:
                                      _isSelected(id) ? c.onPlum : c.ink2)),
                        ),
                        if (count != null)
                          Text('$count',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _isSelected(id)
                                      ? c.onPlum.withValues(alpha: 0.75)
                                      : c.ink3)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _sheet(AppLocalizations l10n, {required bool withChips}) {
    final c = PosColors.of(context);
    final searchRow = Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: LayoutBuilder(builder: (context, box) {
        final roomy = box.maxWidth >= 560;
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                focusNode: widget.searchFocus,
                onChanged: _onSearchChanged,
                onSubmitted: _onSubmitted,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  hintText: l10n.catalogSearchHint,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: Colors.transparent, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  prefixIcon: Icon(Icons.qr_code_scanner, color: c.ink3),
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
            const SizedBox(width: 10),
            if (roomy) ...[
              _viewSwitch(l10n),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(l10n.catalogCamera),
                style: OutlinedButton.styleFrom(
                    foregroundColor: c.ink, minimumSize: const Size(0, 52)),
                onPressed: () => openCameraAndAddToCart(context),
              ),
            ] else ...[
              IconButton(
                tooltip: _compact ? l10n.catalogPhotos : l10n.catalogCompact,
                icon: Icon(_compact
                    ? Icons.image_outlined
                    : Icons.view_headline_outlined),
                onPressed: () => _setCompact(!_compact),
              ),
              IconButton.outlined(
                tooltip: l10n.catalogCamera,
                icon: const Icon(Icons.photo_camera_outlined),
                onPressed: () => openCameraAndAddToCart(context),
              ),
            ],
          ],
        );
      }),
    );

    return Material(
      color: c.sheet,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.only(
        topStart: Radius.circular(26),
        topEnd: Radius.circular(12),
        bottomStart: Radius.circular(12),
        bottomEnd: Radius.circular(12),
      ),
      child: Column(
        mainAxisSize: widget.fill ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The fixed search row: never scrolls away.
          searchRow,
          if (widget.fill) ...[
            if (withChips) _chips(l10n),
            Expanded(child: _grid(l10n)),
          ] else ...[
            // Narrow screens: the products fold away to leave room for the
            // sale.
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Row(
                  children: [
                    Text(l10n.catalogProducts,
                        style: Brand.display(context, size: 15)),
                    const Spacer(),
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                        color: c.ink3),
                  ],
                ),
              ),
            ),
            if (_expanded) ...[
              _chips(l10n),
              SizedBox(height: 260, child: _grid(l10n)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _viewSwitch(AppLocalizations l10n) {
    final c = PosColors.of(context);
    Widget option(bool compact, String label) {
      final on = _compact == compact;
      return Material(
        color: on ? c.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => _setCompact(compact),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: on ? c.sheet : c.ink2)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: c.sheet2, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        option(false, l10n.catalogPhotos),
        const SizedBox(width: 2),
        option(true, l10n.catalogCompact),
      ]),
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
    final rtl = Directionality.of(context) == TextDirection.rtl;

    final c = PosColors.of(context);

    Widget chip(int? id, String label) {
      final selected = _isSelected(id);
      return Padding(
        key: _chipKeys.putIfAbsent(id, GlobalKey.new),
        padding: const EdgeInsetsDirectional.only(end: 6),
        child: ChoiceChip(
          avatar: selected
              ? null
              : Center(
                  child: Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                        color: _hueOf(id),
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: c.plum,
          backgroundColor: c.sheet,
          side: BorderSide(color: selected ? c.plum : c.rule),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          labelStyle: TextStyle(
            color: selected ? c.onPlum : c.ink2,
            fontWeight: FontWeight.w600,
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
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _compact ? 180 : 186,
        mainAxisExtent: _compact ? 108 : 212,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _products.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, i) {
        if (i >= _products.length) {
          return const Center(child: CircularProgressIndicator());
        }
        final p = _products[i];
        return _ProductTile(
          product: p,
          currency: currency,
          compact: _compact,
          hue: _hueOf(p.categoryId),
          glyph: _glyphOf(p),
          qtyInCart: inCart[p.id] ?? 0,
          onAdd: p.active ? () => _add(p) : null,
        );
      },
    );
  }
}

/// The whole tile is the button: a tap adds one. A saffron chip counts what
/// is already in the cart.
class _ProductTile extends StatelessWidget {
  final Product product;
  final String? currency;
  final bool compact;
  final Color hue;
  final IconData glyph;
  final double qtyInCart;
  final VoidCallback? onAdd;

  const _ProductTile({
    required this.product,
    required this.currency,
    required this.compact,
    required this.hue,
    required this.glyph,
    required this.qtyInCart,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final c = PosColors.of(context);
    final name = localeName(product.name, localeService.locale.languageCode);
    final inCart = qtyInCart > 0;
    final tint = Color.alphaBlend(
        hue.withValues(alpha: compact ? 0.11 : 0.14), c.sheet);
    final title = Text(
      name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Brand.display(context,
          size: 14, weight: FontWeight.w600, height: 1.25),
    );
    final price = Row(
      children: [
        Flexible(
          child: Text(formatMoney(product.price, currency),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Brand.display(context, size: 15)),
        ),
        if (product.soldByWeight) ...[
          const SizedBox(width: 4),
          Icon(Icons.scale_outlined, size: 15, color: c.ink3),
        ],
      ],
    );

    final body = compact
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Container(width: 4, color: hue),
              ),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                            end: inCart ? 28 : 0),
                        child: title,
                      ),
                      price,
                    ],
                  ),
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ColoredBox(
                  color: tint,
                  child: ProductImage(
                    imageResourceId: product.imageResourceId,
                    fit: BoxFit.contain,
                    fallback: Center(child: Icon(glyph, size: 54, color: hue)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 36, child: title),
                    const SizedBox(height: 6),
                    price,
                  ],
                ),
              ),
            ],
          );

    return Opacity(
      opacity: onAdd != null ? 1 : 0.5,
      child: Material(
        color: compact ? tint : c.sheet,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onAdd,
          child: Stack(
            children: [
              Positioned.fill(child: body),
              // The outline sits on top so the photo cannot cover it.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: inCart
                          ? Border.all(color: c.saffron, width: 2)
                          : compact
                              ? null
                              : Border.all(color: c.rule),
                    ),
                  ),
                ),
              ),
              if (inCart)
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 26, minHeight: 26),
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.saffron,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: c.sheet, width: 2),
                    ),
                    child: Text(
                      formatQuantity(qtyInCart),
                      style: Brand.display(context,
                          size: 12, color: c.onSaffron),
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
