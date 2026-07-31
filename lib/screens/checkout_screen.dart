import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_theme.dart';
import '../models/bill.dart';
import '../models/bill_item.dart';
import '../models/cart_item.dart';
import '../providers/bill_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/navigation_provider.dart';
import '../services/pdf_service.dart';
import 'package:printing/printing.dart';

class CheckoutScreen extends StatefulWidget {
  final List<CartItem> cartItems;

  const CheckoutScreen({super.key, required this.cartItems});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _discountCodeCtrl = TextEditingController();
  final TextEditingController _customerNameCtrl = TextEditingController();
  final TextEditingController _customerPhoneCtrl = TextEditingController();
  final TextEditingController _cashierNameCtrl = TextEditingController(text: 'Yash Singh');
  
  String _selectedPaymentMode = 'Cash';
  double _discount = 0;
  bool _isSaving = false;
  bool _discountApplied = false;
  String _appliedDiscountLabel = '';

  double get _subtotal =>
      widget.cartItems.fold<double>(0.0, (s, i) => s + i.subtotal);
  double get _discountedSubtotal => _subtotal - _discount;
  
  // Calculate total GST from individual items
  double get _grandTotal => _discountedSubtotal;

  @override
  void dispose() {
    _discountCodeCtrl.dispose();
    _customerNameCtrl.dispose();
    _customerPhoneCtrl.dispose();
    _cashierNameCtrl.dispose();
    super.dispose();
  }

  void _applyDiscount() {
    final code = _discountCodeCtrl.text.trim().toUpperCase();
    if (code == 'LOYALTY') {
      setState(() {
        _discount = 150.0;
        _discountApplied = true;
        _appliedDiscountLabel = 'Applied Discount (Loyalty)';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Loyalty discount applied!')),
      );
    } else if (code.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid discount code')),
      );
    }
  }

  Future<void> _sendToWhatsApp() async {
    // We generate a PDF bill that represents exactly what was purchased
    final bill = Bill(
      billNumber: 'PREVIEW',
      totalAmount: _subtotal,
      discount: _discount,
      finalAmount: _grandTotal,
      cashierName: _cashierNameCtrl.text,
      createdAt: DateTime.now(),
      customerName: _customerNameCtrl.text.trim().isEmpty ? 'Valued Customer' : _customerNameCtrl.text.trim(),
      customerPhone: _customerPhoneCtrl.text.trim(),
      paymentMethod: _selectedPaymentMode,
      items: widget.cartItems.map((i) => BillItem(
        billId: 'PREVIEW',
        productId: i.productId,
        productName: i.productName,
        barcode: i.barcode,
        unitPrice: i.unitPrice,
        quantity: i.quantity,
        subtotal: i.subtotal,
        weight: i.weight,
        unit: i.unit,
      )).toList(),
    );

    try {
      final bytes = await PdfService.generatePdfBytes(bill);
      // Use the printing package to trigger the native share dialog with the PDF attached
      await Printing.sharePdf(
        bytes: bytes, 
        filename: 'ShringarMandir_Receipt.pdf'
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate PDF: $e')),
      );
    }
  }

  Future<void> _saveBill() async {
    setState(() => _isSaving = true);
    final billProvider = context.read<BillProvider>();
    final cartProvider = context.read<CartProvider>();
    
    try {
      final bill = cartProvider.isEditing 
        ? await billProvider.updateBill(
            billId: cartProvider.editingBillId!,
            items: widget.cartItems,
            discount: _discount,
            customerName: _customerNameCtrl.text.trim().isEmpty ? 'Valued Customer' : _customerNameCtrl.text.trim(),
            customerPhone: _customerPhoneCtrl.text.trim(),
            paymentMethod: _selectedPaymentMode,
          )
        : await billProvider.saveBill(
            items: widget.cartItems,
            discount: _discount,
            customerName: _customerNameCtrl.text.trim().isEmpty ? 'Valued Customer' : _customerNameCtrl.text.trim(),
            customerPhone: _customerPhoneCtrl.text.trim(),
            paymentMethod: _selectedPaymentMode,
          );
      
      if (!mounted) return;
      setState(() => _isSaving = false);

      if (bill != null) {
        final isEdit = cartProvider.isEditing;
        cartProvider.clearCart();
        
        if (mounted) {
          setState(() => _isSaving = false);
          _showReceiptDialog(bill);
          
          if (isEdit) {
            // Switch to History tab (index 1)
            context.read<NavigationProvider>().setIndex(1);
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save bill: ${billProvider.error}')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showReceiptDialog(Bill bill) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ReceiptDialog(bill: bill, onWhatsApp: _sendToWhatsApp),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Icon(Icons.storefront_rounded, color: AppTheme.primary, size: 24),
            const SizedBox(width: 10),
            Text('ShopKeep POS', 
              style: GoogleFonts.hankenGrotesk(
                color: AppTheme.primary, 
                fontWeight: FontWeight.w700,
                fontSize: 22,
              )
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Color(0xFF444444)),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      _buildItemsCard(),
                      _buildDetailsCard(),
                      _buildPaymentModeCard(),
                      _buildBillingSummaryCard(),
                    ],
                  ),
                ),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Review Bill', 
            style: GoogleFonts.hankenGrotesk(
              fontSize: 28, 
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A1C1E),
            )
          ),
          const SizedBox(height: 4),
          Text(
            'Today, ${DateFormat('h:mm a').format(DateTime.now())}',
            style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF74777F)),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text('Items', 
              style: GoogleFonts.inter(
                fontSize: 14, 
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1A1C1E),
              )
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F4)),
          ...widget.cartItems.map((item) => _buildItemRow(item)),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildItemRow(CartItem item) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName, 
                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFF1A1C1E))
                ),
                const SizedBox(height: 2),
                Text(item.barcode.isEmpty ? 'PRODUCT' : 'SKU: ${item.barcode}'.toUpperCase(), 
                  style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF74777F))
                ),
                Text('${item.quantity} x ₹${item.unitPrice.toStringAsFixed(2)}', 
                  style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF44474E))
                ),
              ],
            ),
          ),
          Text('₹${item.subtotal.toStringAsFixed(2)}', 
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFF1A1C1E))
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Customer & Bill Details', 
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF1A1C1E))
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _customerNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Customer Name',
              hintText: 'Enter name',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _customerPhoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'WhatsApp Number',
              hintText: 'Enter 10-digit number',
              prefixIcon: Icon(Icons.phone_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cashierNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Cashier Name',
              hintText: 'e.g. Yash Singh',
              prefixIcon: Icon(Icons.badge_outlined),
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentModeCard() {
    final modes = ['Cash', 'UPI', 'Card'];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Payment Mode', 
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF1A1C1E))
          ),
          const SizedBox(height: 12),
          Row(
            children: modes.map((mode) {
              final isSelected = _selectedPaymentMode == mode;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(mode, style: GoogleFonts.inter(fontSize: 13, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
                    selected: isSelected,
                    selectedColor: AppTheme.primary.withOpacity(0.2),
                    checkmarkColor: AppTheme.primary,
                    onSelected: (val) {
                      if (val) setState(() => _selectedPaymentMode = mode);
                    },
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBillingSummaryCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildSummaryRow('Subtotal', '₹${_subtotal.toStringAsFixed(2)}'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _discountCodeCtrl,
                        decoration: InputDecoration(
                          hintText: 'Add discount code',
                          suffixIcon: const Icon(Icons.local_offer_outlined, size: 20),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: _applyDiscount,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Apply'),
                    ),
                  ],
                ),
                if (_discountApplied) ...[
                  const SizedBox(height: 12),
                  _buildSummaryRow(_appliedDiscountLabel, '-₹${_discount.toStringAsFixed(2)}', valueColor: AppTheme.primary),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F8F6),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('GRAND TOTAL', 
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF44474E), letterSpacing: 1)
                ),
                const SizedBox(height: 4),
                Text('₹${_grandTotal.toStringAsFixed(2)}', 
                  style: GoogleFonts.hankenGrotesk(fontSize: 42, fontWeight: FontWeight.w800, color: AppTheme.primary)
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF44474E))),
        Text(value, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: valueColor ?? const Color(0xFF1A1C1E))),
      ],
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _sendToWhatsApp,
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              label: const FittedBox(child: Text('Send to WhatsApp', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => PdfService.printReceipt(Bill(
                    billNumber: 'PREVIEW',
                    totalAmount: _subtotal,
                    discount: _discount,
                    finalAmount: _grandTotal,
                    cashierName: _cashierNameCtrl.text,
                    createdAt: DateTime.now(),
                    items: widget.cartItems.map((i) => BillItem(
                      billId: 'PREVIEW',
                      productId: i.productId,
                      productName: i.productName,
                      barcode: i.barcode,
                      unitPrice: i.unitPrice,
                      quantity: i.quantity,
                      subtotal: i.subtotal,
                    )).toList(),
                  )),
                  icon: const Icon(Icons.print_outlined),
                  label: const FittedBox(child: Text('Print Receipt')),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Color(0xFFD1D1D1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveBill,
                  icon: _isSaving 
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_outlined),
                  label: FittedBox(child: Text(_isSaving ? 'Saving...' : 'Save & Close')),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceiptDialog extends StatelessWidget {
  final Bill bill;
  final VoidCallback onWhatsApp;
  const _ReceiptDialog({required this.bill, required this.onWhatsApp});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline, color: AppTheme.primary, size: 64),
            const SizedBox(height: 16),
            Text('Bill Saved!', style: GoogleFonts.hankenGrotesk(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('Grand Total: ₹${bill.finalAmount.toStringAsFixed(2)}', style: GoogleFonts.inter(fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onWhatsApp();
                },
                icon: const Icon(Icons.send_rounded, color: Colors.white),
                label: const Text('Send to WhatsApp', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => PdfService.printReceipt(bill),
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
                    child: const Text('Print'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
