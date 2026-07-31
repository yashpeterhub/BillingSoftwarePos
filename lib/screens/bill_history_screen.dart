import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/app_theme.dart';
import '../models/bill.dart';
import '../providers/bill_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/navigation_provider.dart';
import '../services/pdf_service.dart';
import 'package:printing/printing.dart';

class BillHistoryScreen extends StatefulWidget {
  const BillHistoryScreen({super.key});

  @override
  State<BillHistoryScreen> createState() => _BillHistoryScreenState();
}

class _BillHistoryScreenState extends State<BillHistoryScreen> {
  final Set<String> _expandedBills = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BillProvider>().fetchBills();
    });
  }

  void _shareOnWhatsApp(Bill bill) async {
    try {
      final bytes = await PdfService.generatePdfBytes(bill);
      await Printing.sharePdf(
        bytes: bytes, 
        filename: 'Receipt_${bill.billNumber}.pdf'
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Bill History')),
      body: Consumer<BillProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) return const Center(child: CircularProgressIndicator());
          if (provider.bills.isEmpty) return const Center(child: Text('No bills found'));
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: provider.bills.length,
            itemBuilder: (_, index) {
              final bill = provider.bills[index];
              final isExpanded = _expandedBills.contains(bill.id);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    ListTile(
                      title: Text(
                        (bill.customerName != null && bill.customerName!.isNotEmpty)
                            ? bill.customerName!.toUpperCase()
                            : 'CASH SALE',
                        style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      subtitle: Text(
                        '${bill.billNumber} • ${DateFormat('MMM d, h:mm a').format(bill.createdAt)}',
                        style: GoogleFonts.inter(fontSize: 12),
                      ),
                      trailing: Text('₹${bill.finalAmount.toStringAsFixed(0)}',
                          style: GoogleFonts.hankenGrotesk(
                               fontWeight: FontWeight.w800,
                               color: AppTheme.primary,
                               fontSize: 16)),
                      onTap: () => setState(() => isExpanded ? _expandedBills.remove(bill.id) : _expandedBills.add(bill.id!)),
                    ),
                    if (isExpanded) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.print_rounded),
                              onPressed: () => PdfService.printReceipt(bill),
                              tooltip: 'Print',
                            ),
                            IconButton(
                              icon: const Icon(Icons.share_rounded),
                              onPressed: () => _shareOnWhatsApp(bill),
                              tooltip: 'Share',
                            ),
                             IconButton(
                               icon: const Icon(Icons.edit_document),
                               onPressed: () {
                                 context.read<CartProvider>().loadFromBill(bill);
                                 context.read<NavigationProvider>().setIndex(0);
                               },
                               tooltip: 'Edit / Add Items',
                               color: AppTheme.primary,
                             ),
                          ],
                        ),
                      ),

                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
