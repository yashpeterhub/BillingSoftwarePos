import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/app_theme.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import 'add_edit_product_screen.dart';

class ProductInventoryScreen extends StatefulWidget {
  const ProductInventoryScreen({super.key});

  @override
  State<ProductInventoryScreen> createState() => _ProductInventoryScreenState();
}

class _ProductInventoryScreenState extends State<ProductInventoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().fetchProducts();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Timer? _debounce;

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (value.isEmpty) {
        context.read<ProductProvider>().fetchProducts();
      } else {
        context.read<ProductProvider>().searchProducts(value);
      }
    });
  }

  void _confirmDelete(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text('Are you sure you want to delete "${product.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<ProductProvider>().deleteProduct(product.id!);
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceContainerLowest,
        title: Text('Product Inventory', style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search inventory...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(99)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(width: 8),
                Consumer<ProductProvider>(
                  builder: (context, provider, _) {
                    return FilterChip(
                      label: const Text('Low Stock'),
                      selected: provider.isLowStockFilter,
                      onSelected: (val) => provider.toggleLowStockFilter(),
                      selectedColor: AppTheme.error.withOpacity(0.1),
                      checkmarkColor: AppTheme.error,
                      labelStyle: TextStyle(
                        color: provider.isLowStockFilter ? AppTheme.error : AppTheme.onSurface,
                        fontWeight: provider.isLowStockFilter ? FontWeight.bold : FontWeight.normal,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(child: _buildProductList()),

        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddEditProductScreen()),
        ).then((_) {
          if (mounted) {
            context.read<ProductProvider>().fetchProducts();
          }
        }),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildProductList() {
    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) return const Center(child: CircularProgressIndicator());
        if (provider.products.isEmpty) return const Center(child: Text('No products found'));
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: provider.products.length,
          itemBuilder: (_, index) {
            final p = provider.products[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: p.imageUrl != null 
                    ? CachedNetworkImage(
                        imageUrl: p.imageUrl!, 
                        width: 48, 
                        height: 48, 
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                        errorWidget: (context, url, error) => const Icon(Icons.broken_image_rounded, color: AppTheme.outline),
                      )
                    : const Icon(Icons.inventory_2_rounded, color: AppTheme.outline),
                ),
                title: Text(p.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                subtitle: Text('Stock: ${p.stock} • ₹${p.price}', style: GoogleFonts.inter(fontSize: 12)),
                trailing: IconButton(icon: const Icon(Icons.delete_outline, color: AppTheme.error), onPressed: () => _confirmDelete(context, p)),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AddEditProductScreen(product: p)),
                ).then((_) {
                  if (mounted) {
                    provider.fetchProducts();
                  }
                }),
              ),
            );
          },
        );
      },
    );
  }
}
