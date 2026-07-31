import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../widgets/cart_item_widget.dart';
import '../services/supabase_service.dart';
import 'checkout_screen.dart';
import 'login_screen.dart';

class BillingScreen extends StatefulWidget {
  final bool isActive;
  const BillingScreen({super.key, this.isActive = true});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen>
    with WidgetsBindingObserver {

  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    returnImage: false,
  );


  bool _isProcessingScan = false;
  bool _isScannerActive = false;
  String? _lastScannedBarcode;
  DateTime? _lastScanTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant BillingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive && _isScannerActive) {
        _scannerController.start();
      } else {
        _scannerController.stop();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _scannerController.stop();
    } else if (state == AppLifecycleState.resumed && _isScannerActive) {
      _scannerController.start();
    }
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isProcessingScan) return;
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode == null || barcode.isEmpty) return;

    // Debounce: ignore if same barcode scanned within 3 seconds
    final now = DateTime.now();
    if (_lastScannedBarcode == barcode && 
        _lastScanTime != null && 
        now.difference(_lastScanTime!).inMilliseconds < 3000) {
      return;
    }

    setState(() => _isProcessingScan = true);
    _lastScannedBarcode = barcode;
    _lastScanTime = now;
    
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);

    final productProvider = context.read<ProductProvider>();
    final cartProvider = context.read<CartProvider>();
    final product = await productProvider.getByBarcode(barcode);

    if (!mounted) return;

    if (product != null) {
      cartProvider.addProduct(product);
      _showScanSuccess(product);
    } else {
      _showProductNotFound(barcode);
    }

    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() => _isProcessingScan = false);

  }

  void _showScanSuccess(Product product) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_rounded, color: AppTheme.inversePrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${product.name} added to cart',
                style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
          ),
        ]),
        duration: const Duration(milliseconds: 1000),
        backgroundColor: const Color(0xFF2D3133),
      ),
    );
  }

  void _showProductNotFound(String barcode) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_rounded, color: Color(0xFFFF8A80)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Product not found. Please register it first.',
              style: GoogleFonts.inter(fontWeight: FontWeight.w500),
            ),
          ),
        ]),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF2D3133),
        action: SnackBarAction(
          label: 'Add Product',
          textColor: AppTheme.inversePrimary,
          onPressed: () {
            // Navigate to add product
          },
        ),
      ),
    );
  }

  void _showManualSearch() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ManualSearchSheet(
        onProductSelected: (product) {
          context.read<CartProvider>().addProduct(product);
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showManualBarcodeDialog() {
    final TextEditingController ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Enter Barcode', style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'Type barcode number...',
            prefixIcon: Icon(Icons.keyboard_rounded),
          ),
          onSubmitted: (v) {
            Navigator.pop(context);
            _processManualBarcode(v);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppTheme.onSurfaceVariant)),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _processManualBarcode(ctrl.text);
            },
            style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
            child: Text('Add', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _processManualBarcode(String barcode) async {
    if (barcode.isEmpty) return;
    
    setState(() => _isProcessingScan = true);
    final productProvider = context.read<ProductProvider>();
    final cartProvider = context.read<CartProvider>();
    
    final product = await productProvider.getByBarcode(barcode);
    
    if (!mounted) return;
    setState(() => _isProcessingScan = false);

    if (product != null) {
      cartProvider.addProduct(product);
      _showScanSuccess(product);
    } else {
      _showProductNotFound(barcode);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      resizeToAvoidBottomInset: false,
      appBar: _buildAppBar(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 800) {
            // Desktop/Tablet Dashboard Layout
            return Row(
              children: [
                // Left Pane: Scanner area
                Expanded(
                  flex: 11,
                  child: Container(
                    color: AppTheme.surfaceContainerLowest,
                    child: Column(
                      children: [
                        _buildScannerSection(),
                        Expanded(
                          child: Center(
                            child: Opacity(
                              opacity: 0.3,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.storefront_rounded, size: 100, color: AppTheme.primary),
                                  const SizedBox(height: 16),
                                  Text('Shringar Mandir POS System', style: GoogleFonts.hankenGrotesk(fontSize: 24, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: AppTheme.outlineVariant),
                // Right Pane: Cart and Checkout
                Expanded(
                  flex: 9,
                  child: Column(
                    children: [
                      Expanded(child: _buildCartSection()),
                      _buildBottomBar(),
                    ],
                  ),
                ),
              ],
            );
          } else {
            // Mobile Stacked Layout
            return Column(
              children: [
                _buildScannerSection(),
                Expanded(child: _buildCartSection()),
                _buildBottomBar(),
              ],
            );
          }
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.surfaceContainerLowest,
      title: Row(
        children: [
          const Icon(Icons.storefront_rounded, color: AppTheme.primary, size: 26),
          const SizedBox(width: 8),
          Text('SHRINGAR MANDIR',
              style: GoogleFonts.hankenGrotesk(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary)),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(30),
        child: Consumer<CartProvider>(
          builder: (context, cart, _) {
            if (!cart.isEditing) return const SizedBox.shrink();
            return Container(
              color: AppTheme.primary,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Center(
                child: Text(
                  'EDITING BILL: ${cart.editingBillNumber}',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        ),
      ),

      actions: [
        IconButton(
          icon: const Icon(Icons.keyboard_alt_outlined),
          onPressed: _showManualBarcodeDialog,
          tooltip: 'Enter Barcode Manually',
        ),
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: _showManualSearch,
          tooltip: 'Search by Name',
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) {
            if (value == 'clear') {
              _confirmClearCart(context.read<CartProvider>());
            } else if (value == 'refresh') {
              context.read<ProductProvider>().fetchProducts();
            } else if (value == 'custom') {
              _showCustomItemDialog();
            } else if (value == 'logout') {
              _logout();
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'custom',
              child: Row(
                children: [
                  Icon(Icons.add_box_rounded, size: 20),
                  SizedBox(width: 10),
                  Text('Add Custom Item'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'refresh',
              child: Row(
                children: [
                  Icon(Icons.refresh_rounded, size: 20),
                  SizedBox(width: 10),
                  Text('Refresh Products'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, size: 20, color: AppTheme.error),
                  SizedBox(width: 10),
                  Text('Logout Client', style: TextStyle(color: AppTheme.error)),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'clear',
              child: Row(
                children: [
                  Icon(Icons.delete_sweep_rounded, size: 20, color: AppTheme.error),
                  SizedBox(width: 10),
                  Text('Clear Cart', style: TextStyle(color: AppTheme.error)),
                ],
              ),
            ),
          ],
        ),
      ],

    );
  }

  void _showCustomItemDialog() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Add Custom Item', style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Item Name',
                prefixIcon: Icon(Icons.label_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: 'Price (₹)',
                prefixIcon: Icon(Icons.currency_rupee_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppTheme.onSurfaceVariant)),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final priceText = priceCtrl.text.trim();
              if (name.isNotEmpty && priceText.isNotEmpty) {
                final price = double.tryParse(priceText);
                if (price != null && price > 0) {
                  final customProduct = Product(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    barcode: 'CUSTOM_${DateTime.now().millisecondsSinceEpoch}',
                    price: price,
                    stock: 999,
                  );
                  context.read<CartProvider>().addProduct(customProduct);
                  Navigator.pop(context);
                  _showScanSuccess(customProduct);
                }
              }
            },
            child: Text('Add', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerSection() {
    // Make scanner height responsive: 35% of screen height, but at least 250 and max 400
    final screenHeight = MediaQuery.of(context).size.height;
    final scannerHeight = (screenHeight * 0.35).clamp(250.0, 400.0);

    return Container(
      height: scannerHeight,
      width: double.infinity,
      color: Colors.black,
      child: Stack(
        children: [
          if (_isScannerActive)
            MobileScanner(
              key: ValueKey(widget.isActive),
              controller: _scannerController,
              onDetect: _onBarcodeDetected,
            )
          else
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_scanner_rounded, size: 48, color: Colors.white.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _isScannerActive = true);
                      _scannerController.start();
                    },
                    icon: const Icon(Icons.videocam_rounded),
                    label: const Text('Tap to Scan Barcode'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),

          // Corner brackets overlay
          if (_isScannerActive)
            Positioned.fill(
              child: CustomPaint(painter: _ScannerOverlayPainter()),
            ),
          
          // Scanning label
          if (_isScannerActive)
            Positioned(
              bottom: 16,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        _isProcessingScan ? 'Processing...' : 'Scan product barcode',
                        style: GoogleFonts.inter(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCartSection() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        if (cart.isEmpty) {
          return _buildEmptyCart();
        }
        return Column(
          children: [
            // Cart Header
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Text(
                    'Cart (${cart.itemCount} item${cart.itemCount == 1 ? '' : 's'})',
                    style: GoogleFonts.hankenGrotesk(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.onSurface),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _confirmClearCart(cart),
                    icon: const Icon(Icons.dehaze_rounded,
                        size: 16, color: AppTheme.primary),
                    label: Text('Clear All',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primary)),
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8)),
                  ),
                ],
              ),
            ),
            // Cart Items
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: cart.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  return CartItemWidget(item: cart.items[index]);
                },
              ),
            ),
            const SizedBox(height: 8),
            // Subtotal row
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Text('Subtotal',
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppTheme.onSurfaceVariant)),
                  const Spacer(),
                  Text(
                    '₹${_formatAmount(cart.subtotal)}',
                    style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurface),
                  ),
                ],
              ),
            ),
            // Total Amount Banner
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.tealLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text('Total Amount',
                      style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary)),
                  const Spacer(),
                  Text(
                    '₹${_formatAmount(cart.subtotal)}',
                    style: GoogleFonts.hankenGrotesk(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined,
              size: 64, color: AppTheme.outlineVariant),
          const SizedBox(height: 16),
          Text('Cart is empty',
              style: GoogleFonts.hankenGrotesk(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Text('Scan a product barcode to begin',
              style: GoogleFonts.inter(
                  fontSize: 14, color: AppTheme.outline)),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: AppTheme.surfaceContainerLowest,
          ),
          child: SafeArea(
            top: false,
            child: FilledButton.icon(
                    onPressed: cart.isEmpty
                  ? null
                  : () async {
                      try {
                        await _scannerController.stop();
                      } catch (e) {
                        debugPrint('Scanner stop error: $e');
                      }
                      
                      if (!mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CheckoutScreen(cartItems: cart.items.toList()),
                        ),
                      ).then((_) {
                        try {
                          _scannerController.start();
                        } catch (e) {
                          debugPrint('Scanner start error: $e');
                        }
                      });
                    },
              icon: const Icon(Icons.receipt_long_rounded),
              label: Text(cart.isEditing ? 'Update Bill' : 'Generate Bill'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                disabledBackgroundColor: AppTheme.surfaceContainerHigh,
                disabledForegroundColor: AppTheme.outline,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                textStyle: GoogleFonts.inter(
                    fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmClearCart(CartProvider cart) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Clear Cart?',
            style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w700)),
        content: Text('All items will be removed from the current bill.',
            style: GoogleFonts.inter()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppTheme.onSurfaceVariant)),
          ),
          FilledButton(
            onPressed: () {
              cart.clearCart();
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
                backgroundColor: AppTheme.error,
                minimumSize: const Size(0, 40)),
            child: Text('Clear All',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Confirm Logout', style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to log out of Shringar Mandir?', style: GoogleFonts.inter()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppTheme.onSurfaceVariant)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error, minimumSize: const Size(80, 40)),
            child: Text('Logout', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await SupabaseService().signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  String _formatAmount(double amount) {
    return amount.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const margin = 60.0;
    const cornerLen = 24.0;
    final left = margin;
    final top = margin * 0.6;
    final right = size.width - margin;
    final bottom = size.height - margin * 0.6;

    canvas.drawLine(Offset(left, top + cornerLen), Offset(left, top), paint);
    canvas.drawLine(Offset(left, top), Offset(left + cornerLen, top), paint);
    canvas.drawLine(Offset(right - cornerLen, top), Offset(right, top), paint);
    canvas.drawLine(Offset(right, top), Offset(right, top + cornerLen), paint);
    canvas.drawLine(
        Offset(left, bottom - cornerLen), Offset(left, bottom), paint);
    canvas.drawLine(Offset(left, bottom), Offset(left + cornerLen, bottom), paint);
    canvas.drawLine(
        Offset(right - cornerLen, bottom), Offset(right, bottom), paint);
    canvas.drawLine(
        Offset(right, bottom - cornerLen), Offset(right, bottom), paint);

    final linePaint = Paint()
      ..color = AppTheme.primary.withOpacity(0.6)
      ..strokeWidth = 2;
    canvas.drawLine(
        Offset(left + 4, (top + bottom) / 2),
        Offset(right - 4, (top + bottom) / 2),
        linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ManualSearchSheet extends StatefulWidget {
  final Function(Product) onProductSelected;

  const _ManualSearchSheet({required this.onProductSelected});

  @override
  State<_ManualSearchSheet> createState() => _ManualSearchSheetState();
}

class _ManualSearchSheetState extends State<_ManualSearchSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Product> _results = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _isSearching = true);
    final provider = context.read<ProductProvider>();
    await provider.searchProducts(query);
    if (!mounted) return;
    final products = provider.products;
    if (mounted) {
      setState(() {
        _results = products;
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: AppTheme.outlineVariant,
                borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search by name or barcode...',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(99),
                  borderSide: const BorderSide(color: AppTheme.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(99),
                  borderSide: const BorderSide(color: AppTheme.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(99),
                  borderSide:
                      const BorderSide(color: AppTheme.primary, width: 2),
                ),
              ),
              onChanged: _search,
            ),
          ),
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _results.length,
                    itemBuilder: (_, i) {
                      final p = _results[i];
                      return ListTile(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.tealLight,
                          child: Text(p.name[0].toUpperCase(),
                              style: GoogleFonts.hankenGrotesk(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary)),
                        ),
                        title: Text(p.name,
                            style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600)),
                        subtitle: Text('${p.barcode} • Stock: ${p.stock}',
                            style: GoogleFonts.inter(
                                fontSize: 12,
                                color: p.stock < 10 ? AppTheme.error : AppTheme.onSurfaceVariant)),
                        trailing: Text('₹${p.price.toStringAsFixed(2)}',
                            style: GoogleFonts.hankenGrotesk(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary)),
                        onTap: () => widget.onProductSelected(p),

                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
