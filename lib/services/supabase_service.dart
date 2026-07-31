import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../models/product.dart';
import '../models/bill.dart';
import '../models/bill_item.dart';
import '../models/cart_item.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  static Completer<void>? _initCompleter;

  static void markInitialized() {
    _initCompleter ??= Completer<void>();
    if (!_initCompleter!.isCompleted) {
      _initCompleter!.complete();
    }
  }

  static Future<void> ensureInitialized() async {
    _initCompleter ??= Completer<void>();
    await _initCompleter!.future;
  }

  SupabaseClient get _client => Supabase.instance.client;

  Future<T> _safeCall<T>(Future<T> Function() call) async {
    await ensureInitialized();
    int retries = 0;
    while (true) {
      try {
        return await call();
      } catch (e) {
        final errStr = e.toString().toLowerCase();
        // Automatically retry up to 2 times for transient network/connection issues
        if ((errStr.contains('socketexception') || 
             errStr.contains('timeout') || 
             errStr.contains('failed host lookup') ||
             errStr.contains('connection failed')) && retries < 2) {
          retries++;
          debugPrint('Supabase connection issue, retrying ($retries/2)...');
          await Future.delayed(Duration(seconds: retries * 2));
          continue;
        }
        rethrow;
      }
    }
  }

  // ─── Products ─────────────────────────────────────────────────────

  Future<List<Product>> getAllProducts() async => _safeCall(() async {
    try {
      final response = await _client
          .from(SupabaseConfig.productsTable)
          .select('id, name, barcode, price, stock, category, weight, unit, image_url, created_at')
          .order('name');
      return (response as List).map((e) => Product.fromJson(e)).toList();
    } catch (e) {
      if (e.toString().contains('column') || e.toString().contains('PGRST204')) {
        final response = await _client
            .from(SupabaseConfig.productsTable)
            .select('id, name, barcode, price, stock, category, image_url, created_at')
            .order('name');
        return (response as List).map((e) => Product.fromJson(e)).toList();
      }
      rethrow;
    }
  });

  Future<Product?> getProductByBarcode(String barcode) async => _safeCall(() async {
    try {
      final response = await _client
          .from(SupabaseConfig.productsTable)
          .select('id, name, barcode, price, stock, category, weight, unit, image_url, created_at')
          .eq('barcode', barcode)
          .maybeSingle();
      if (response == null) return null;
      return Product.fromJson(response);
    } catch (e) {
      if (e.toString().contains('column') || e.toString().contains('PGRST204')) {
        final response = await _client
            .from(SupabaseConfig.productsTable)
            .select('id, name, barcode, price, stock, category, image_url, created_at')
            .eq('barcode', barcode)
            .maybeSingle();
        if (response == null) return null;
        return Product.fromJson(response);
      }
      rethrow;
    }
  });

  Future<List<Product>> searchProducts(String query) async {
    if (query.isEmpty) return getAllProducts();
    try {
      final response = await _client
          .from(SupabaseConfig.productsTable)
          .select('id, name, barcode, price, stock, category, weight, unit, image_url, created_at')
          .or('name.ilike.%$query%,barcode.ilike.%$query%')
          .order('name');
      return (response as List).map((e) => Product.fromJson(e)).toList();
    } catch (e) {
      if (e.toString().contains('column') || e.toString().contains('PGRST204')) {
        final response = await _client
            .from(SupabaseConfig.productsTable)
            .select('id, name, barcode, price, stock, category, image_url, created_at')
            .or('name.ilike.%$query%,barcode.ilike.%$query%')
            .order('name');
        return (response as List).map((e) => Product.fromJson(e)).toList();
      }
      rethrow;
    }
  }

  Future<Product> insertProduct(Product product) async => _safeCall(() async {
    Map<String, dynamic> data = product.toJson();
    Map<String, dynamic> response;
    try {
      response = await _client
          .from(SupabaseConfig.productsTable)
          .insert(data)
          .select('id, name, barcode, price, stock, category, weight, unit, image_url, created_at')
          .single();
    } catch (e) {
      if (e.toString().contains('column') || e.toString().contains('PGRST204')) {
        data.remove('unit');
        data.remove('weight');
        response = await _client
            .from(SupabaseConfig.productsTable)
            .insert(data)
            .select('id, name, barcode, price, stock, category, image_url, created_at')
            .single();
      } else {
        rethrow;
      }
    }
    return Product.fromJson(response);
  });

  Future<Product> updateProduct(Product product) async => _safeCall(() async {
    Map<String, dynamic> data = product.toJson();
    Map<String, dynamic> response;
    try {
      response = await _client
          .from(SupabaseConfig.productsTable)
          .update(data)
          .eq('id', product.id!)
          .select('id, name, barcode, price, stock, category, weight, unit, image_url, created_at')
          .single();
    } catch (e) {
      if (e.toString().contains('column') || e.toString().contains('PGRST204')) {
        data.remove('unit');
        data.remove('weight');
        response = await _client
            .from(SupabaseConfig.productsTable)
            .update(data)
            .eq('id', product.id!)
            .select('id, name, barcode, price, stock, category, image_url, created_at')
            .single();
      } else {
        rethrow;
      }
    }
    return Product.fromJson(response);
  });


  Future<void> deleteProduct(String id) async => _safeCall(() async {
    await _client.from(SupabaseConfig.productsTable).delete().eq('id', id);
  });

  Stream<List<Product>> getProductsStream() {
    return _client
        .from(SupabaseConfig.productsTable)
        .stream(primaryKey: ['id'])
        .order('name')
        .map((data) => data.map((e) => Product.fromJson(e)).toList());
  }

  // ─── Product Image Upload ──────────────────────────────────────────

  Future<String?> uploadProductImage(String filePath, String productId) async => _safeCall(() async {
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final ext = filePath.split('.').last;
      final fileName = '$productId.$ext';
      await _client.storage
          .from(SupabaseConfig.productImagesBucket)
          .uploadBinary(fileName, bytes,
              fileOptions: const FileOptions(upsert: true));
      final publicUrl = _client.storage
          .from(SupabaseConfig.productImagesBucket)
          .getPublicUrl(fileName);
      return '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';
    } catch (e) {
      debugPrint('Image upload error: $e');
      return null;
    }
  });

  // ─── Bills ────────────────────────────────────────────────────────

  Future<List<Bill>> getAllBills() async => _safeCall(() async {
    final response = await _client
        .from(SupabaseConfig.billsTable)
        .select('*, ${SupabaseConfig.billItemsTable}(*)')
        .order('created_at', ascending: false);

    return (response as List).map((e) {
      final itemsJson = e[SupabaseConfig.billItemsTable] as List? ?? [];
      final items = itemsJson.map((i) => BillItem.fromJson(i)).toList();
      return Bill.fromJson(e, items: items);
    }).toList();
  });

  Future<Map<String, dynamic>> getDailyStats() async => _safeCall(() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
    final endOfDay =
        DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

    final bills = await _client
        .from(SupabaseConfig.billsTable)
        .select()
        .gte('created_at', startOfDay)
        .lte('created_at', endOfDay);

    final billsList = bills as List;
    final totalRevenue = billsList.fold<double>(
        0, (sum, b) => sum + ((b['final_amount'] as num?)?.toDouble() ?? 0));

    final productCount = await _client
        .from(SupabaseConfig.productsTable)
        .select('id')
        .count(CountOption.exact);

    return {
      'bills_today': billsList.length,
      'revenue_today': totalRevenue,
      'product_count': productCount.count,
    };
  });

  Future<Bill> saveBill({
    required List<CartItem> items,
    required double discount,
    String? customerName,
    String? customerPhone,
    String? paymentMethod,
  }) async => _safeCall(() async {
    final subtotal = items.fold<double>(0, (s, i) => s + i.subtotal);
    final finalAmount = subtotal - discount;
    final billNumber = await _generateBillNumber();

    // Insert bill
    Map<String, dynamic> billData = {
      'bill_number': billNumber,
      'total_amount': subtotal,
      'discount': discount,
      'final_amount': finalAmount,
      'cashier_name': 'Yash Singh',
      'terminal_id': 'MOBILE',
    };

    // Add metadata only if provided
    if (customerName != null) billData['customer_name'] = customerName;
    if (customerPhone != null) billData['customer_phone'] = customerPhone;
    if (paymentMethod != null) billData['payment_method'] = paymentMethod;

    Map<String, dynamic> billResponse;
    try {
      billResponse = await _client
          .from(SupabaseConfig.billsTable)
          .insert(billData)
          .select()
          .single();
    } catch (e) {
      // If metadata columns are missing, try saving without them
      if (e.toString().contains('column') || e.toString().contains('400')) {
        billData.remove('customer_name');
        billData.remove('customer_phone');
        billData.remove('payment_method');
        billResponse = await _client
            .from(SupabaseConfig.billsTable)
            .insert(billData)
            .select()
            .single();
      } else {
        rethrow;
      }
    }


    final billId = billResponse['id']?.toString() ?? '';

    // Insert bill items
    final billItemsData = items.map((item) => item.toBillItem(billId)).toList();
    await _client.from(SupabaseConfig.billItemsTable).insert(billItemsData);

    // Update product stock (non-critical, don't fail bill if this fails)
    for (final item in items) {
      try {
        await _client.rpc('decrement_stock', params: {
          'p_id': item.productId,
          'p_qty': item.quantity,
        });
      } catch (e) {
        try {
          // Fallback if RPC is not defined: manual decrement
          debugPrint('RPC decrement_stock failed, using manual fallback: $e');
          final prod = await _client.from(SupabaseConfig.productsTable).select('stock').eq('id', item.productId).maybeSingle();
          if (prod != null) {
            final currentStock = (prod['stock'] as num?)?.toInt() ?? 0;
            await _client.from(SupabaseConfig.productsTable).update({
              'stock': currentStock - item.quantity
            }).eq('id', item.productId);
          }
        } catch (innerE) {
          debugPrint('Stock update failed for product ${item.productId}: $innerE');
        }
      }
    }

    return await getBillById(billId);
  });


  Future<Bill> updateExistingBill({
    required String billId,
    required List<CartItem> items,
    required double discount,
    String? customerName,
    String? customerPhone,
    String? paymentMethod,
  }) async => _safeCall(() async {
    final subtotal = items.fold<double>(0, (s, i) => s + i.subtotal);
    final finalAmount = subtotal - discount;

    // 0. Fetch old items to reverse stock
    final oldBill = await getBillById(billId);
    for (final oldItem in oldBill.items) {
      await _client.rpc('increment_stock', params: {
        'p_id': oldItem.productId,
        'p_qty': oldItem.quantity,
      }).catchError((e) async {
        final prod = await _client.from(SupabaseConfig.productsTable).select('stock').eq('id', oldItem.productId).single();
        final currentStock = (prod['stock'] as num).toInt();
        await _client.from(SupabaseConfig.productsTable).update({'stock': currentStock + oldItem.quantity}).eq('id', oldItem.productId);
      });
    }

    // 1. Update bill header
    Map<String, dynamic> updateData = {
      'total_amount': subtotal,
      'discount': discount,
      'final_amount': finalAmount,
    };

    if (customerName != null) updateData['customer_name'] = customerName;
    if (customerPhone != null) updateData['customer_phone'] = customerPhone;
    if (paymentMethod != null) updateData['payment_method'] = paymentMethod;

    try {
      await _client
          .from(SupabaseConfig.billsTable)
          .update(updateData)
          .eq('id', billId);
    } catch (e) {
      if (e.toString().contains('column') || e.toString().contains('400')) {
        updateData.remove('customer_name');
        updateData.remove('customer_phone');
        updateData.remove('payment_method');
        await _client
            .from(SupabaseConfig.billsTable)
            .update(updateData)
            .eq('id', billId);
      } else {
        rethrow;
      }
    }


    // 2. Clear existing items
    await _client
        .from(SupabaseConfig.billItemsTable)
        .delete()
        .eq('bill_id', billId);

    // 3. Insert new items
    final billItemsData = items.map((item) => item.toBillItem(billId)).toList();
    await _client.from(SupabaseConfig.billItemsTable).insert(billItemsData);

    // 4. Deduct new stock
    for (final newItem in items) {
      await _client.rpc('decrement_stock', params: {
        'p_id': newItem.productId,
        'p_qty': newItem.quantity,
      }).catchError((e) async {
        final prod = await _client.from(SupabaseConfig.productsTable).select('stock').eq('id', newItem.productId).single();
        final currentStock = (prod['stock'] as num).toInt();
        await _client.from(SupabaseConfig.productsTable).update({'stock': currentStock - newItem.quantity}).eq('id', newItem.productId);
      });
    }

    return await getBillById(billId);
  });


  Future<Bill> getBillById(String id) async => _safeCall(() async {
    final response = await _client
        .from(SupabaseConfig.billsTable)
        .select('*, ${SupabaseConfig.billItemsTable}(*)')
        .eq('id', id)
        .single();

    final itemsJson = response[SupabaseConfig.billItemsTable] as List? ?? [];
    final items = itemsJson.map((i) => BillItem.fromJson(i)).toList();
    return Bill.fromJson(response, items: items);
  });


  Future<String> _generateBillNumber() async => _safeCall(() async {
    final response = await _client
        .from(SupabaseConfig.billsTable)
        .select('id')
        .count(CountOption.exact);
    final count = response.count + 1;
    return 'SM${count.toString().padLeft(3, '0')}';
  });

  // ─── Authentication ────────────────────────────────────────────────

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String name,
    String? phone,
    String role = 'owner',
    String? employeeId,
    String? ownerEmail,
  }) async {
    return await _safeCall(() async {
      // 1. Sign up the user in Supabase Auth (includes user_metadata)
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': name,
          if (phone != null) 'phone': phone,
          'role': role,
          if (employeeId != null) 'employee_id': employeeId,
          if (ownerEmail != null) 'owner_email': ownerEmail,
        },
      );

      // 2. Safely try to save user info to a custom 'clients' table in Supabase 
      // as requested by the user, wrapping in try-catch so it won't block signup
      // if the table is not set up with specific schemas.
      try {
        if (response.user != null) {
          String? ownerId;
          if (role == 'employee' && ownerEmail != null) {
            try {
              final ownerRes = await _client
                  .from('clients')
                  .select('id')
                  .eq('email', ownerEmail.trim().toLowerCase())
                  .maybeSingle();
              if (ownerRes != null) {
                ownerId = ownerRes['id'];
              }
            } catch (_) {}
          }

          await _client.from('clients').insert({
            'id': response.user!.id,
            'name': name,
            'phone': phone,
            'email': email,
            'role': role,
            'employee_id': employeeId,
            'owner_email': ownerEmail,
            'owner_id': ownerId,
            'created_at': DateTime.now().toIso8601String(),
          });
          debugPrint('Successfully stored user in clients table');
        }
      } catch (dbError) {
        debugPrint('Clients DB table insert skipped or failed: $dbError');
        // Let's also try 'profiles' table as a fallback
        try {
          if (response.user != null) {
            await _client.from('profiles').insert({
              'id': response.user!.id,
              'name': name,
              'phone': phone,
              'email': email,
            });
          }
        } catch (_) {}
      }

      return response;
    });
  }

  Future<AuthResponse> verifyEmailOTP({
    required String email,
    required String token,
  }) async {
    return await _safeCall(() async {
      return await _client.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: token,
      );
    });
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _safeCall(() async {
      final res = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      
      // Perform security check to verify if the employee profile is approved
      try {
        final profile = await _client
            .from('clients')
            .select('role, status')
            .eq('id', res.user!.id)
            .maybeSingle();
            
        if (profile != null) {
          final role = profile['role']?.toString() ?? 'owner';
          final status = profile['status']?.toString() ?? 'approved';
          
          if (role == 'employee' && status == 'pending') {
            await _client.auth.signOut();
            throw Exception(
              'Access Pending: Your registration is currently waiting for approval '
              'by the Store Owner. Please ask your shop owner to approve your clerk account in their Profile settings.'
            );
          } else if (role == 'employee' && status == 'rejected') {
            await _client.auth.signOut();
            throw Exception(
              'Access Denied: Your salesman registration has been rejected '
              'by the Store Owner. Please contact your shop manager.'
            );
          }
        }
      } catch (e) {
        if (e.toString().contains('Access Pending') || e.toString().contains('Access Denied')) {
          rethrow;
        }
      }
      
      return res;
    });
  }

  Future<void> signOut() async {
    await _safeCall(() async {
      await _client.auth.signOut();
    });
  }

  // ─── Store Employee Approvals & Management ─────────────────────────

  Future<List<Map<String, dynamic>>> getStoreEmployees() async => _safeCall(() async {
    final uid = currentUser?.id;
    final email = currentUser?.email;
    if (uid == null || email == null) return [];
    try {
      final response = await _client
          .from('clients')
          .select()
          .eq('role', 'employee')
          .or('owner_id.eq.$uid,owner_email.eq.${email.trim()}')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      debugPrint('Error in getStoreEmployees: $e');
      return [];
    }
  });

  Future<void> updateEmployeeStatus(String employeeUid, String newStatus) async => _safeCall(() async {
    final uid = currentUser?.id;
    await _client
        .from('clients')
        .update({
          'status': newStatus,
          if (uid != null) 'owner_id': uid,
        })
        .eq('id', employeeUid);
  });

  Future<void> deleteEmployee(String employeeUid) async => _safeCall(() async {
    await _client.from('clients').delete().eq('id', employeeUid);
  });

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;

  Future<Map<String, dynamic>?> getClientProfile() async {
    return await _safeCall(() async {
      final uid = currentUser?.id;
      if (uid == null) return null;
      try {
        final data = await _client
            .from('clients')
            .select()
            .eq('id', uid)
            .maybeSingle();
        return data;
      } catch (_) {
        return {
          'name': currentUser?.userMetadata?['name'] ?? 'Client User',
          'phone': currentUser?.userMetadata?['phone'] ?? '',
          'email': currentUser?.email ?? '',
        };
      }
    });
  }

  Future<void> updateClientProfile(String name, String phone) async {
    await _safeCall(() async {
      final uid = currentUser?.id;
      if (uid == null) return;
      
      await _client.auth.updateUser(
        UserAttributes(
          data: {'name': name, 'phone': phone},
        ),
      );
      
      try {
        await _client
            .from('clients')
            .update({'name': name, 'phone': phone})
            .eq('id', uid);
      } catch (_) {}
    });
  }

  // ─── Authorized Employees ──────────────────────────────────────────

  Future<bool> isEmployeeAuthorized({
    required String email,
    required String employeeId,
  }) async => _safeCall(() async {
    try {
      final res = await _client
          .from('employees')
          .select('id')
          .eq('email', email.trim().toLowerCase())
          .eq('employee_id', employeeId.trim().toUpperCase())
          .maybeSingle();
      return res != null;
    } catch (_) {
      // Fallback to true if table is not loaded yet to prevent lockout
      return true;
    }
  });

  Future<List<Map<String, dynamic>>> getAuthorizedEmployees() async => _safeCall(() async {
    final uid = currentUser?.id;
    if (uid == null) return [];
    try {
      final response = await _client
          .from('employees')
          .select()
          .eq('owner_id', uid)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response as List);
    } catch (_) {
      return [];
    }
  });

  Future<void> addAuthorizedEmployee({
    required String employeeId,
    required String email,
  }) async => _safeCall(() async {
    final uid = currentUser?.id;
    if (uid == null) throw Exception('User not authenticated');
    await _client.from('employees').insert({
      'owner_id': uid,
      'employee_id': employeeId.trim().toUpperCase(),
      'email': email.trim().toLowerCase(),
    });
  });

  Future<void> deleteAuthorizedEmployee(String id) async => _safeCall(() async {
    await _client.from('employees').delete().eq('id', id);
  });
}
