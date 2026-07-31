import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_theme.dart';
import '../providers/bill_provider.dart';
import '../providers/navigation_provider.dart';
import '../services/supabase_service.dart';
import 'billing_screen.dart';
import 'product_inventory_screen.dart';
import 'bill_history_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _role = 'owner';
  bool _isProfileLoading = true;
  RealtimeChannel? _employeeChannel;

  @override
  void initState() {
    super.initState();
    _fetchUserRoleAndStats();
  }

  @override
  void dispose() {
    _employeeChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _fetchUserRoleAndStats() async {
    try {
      final service = SupabaseService();
      final profile = await service.getClientProfile();
      if (mounted) {
        setState(() {
          _role = profile?['role'] ?? 'owner';
          _isProfileLoading = false;
        });
      }
      
      // Start live employee registration listener if owner
      if (profile != null && profile['role'] == 'owner') {
        _startRealtimeEmployeeListener(profile['id']);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isProfileLoading = false;
        });
      }
    }
    
    // Fetch stats
    if (mounted) {
      context.read<BillProvider>().fetchStats();
    }
  }

  void _startRealtimeEmployeeListener(String ownerId) {
    final client = Supabase.instance.client;
    final ownerEmail = client.auth.currentUser?.email;
    _employeeChannel?.unsubscribe();

    _employeeChannel = client
        .channel('realtime_employees')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'clients',
          callback: (response) {
            final record = response.newRecord;
            if (record.isEmpty) return;

            final String? role = record['role']?.toString();
            final String? status = record['status']?.toString();
            final String? recordOwnerId = record['owner_id']?.toString();
            final String? employeeId = record['employee_id']?.toString();
            final String? name = record['name']?.toString();
            final String? email = record['email']?.toString();
            final String? clerkId = record['id']?.toString();
            final String? recordOwnerEmail = record['owner_email']?.toString();

            // We only care about new pending employee requests for this owner
            final bool isOwnerMatch = recordOwnerId == ownerId || 
                (ownerEmail != null && recordOwnerEmail != null && recordOwnerEmail.trim().toLowerCase() == ownerEmail.trim().toLowerCase());

            if (role == 'employee' && 
                status == 'pending' && 
                isOwnerMatch &&
                clerkId != null) {
              
              _showLiveApprovalPopup(
                clerkId: clerkId,
                name: name ?? 'New Clerk',
                employeeId: employeeId ?? 'N/A',
                email: email ?? 'N/A',
              );
            }
          },
        );
        
    _employeeChannel!.subscribe();
  }

  void _showLiveApprovalPopup({
    required String clerkId,
    required String name,
    required String employeeId,
    required String email,
  }) {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        bool dialogLoading = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppTheme.error,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Live Registration Request!',
                      style: GoogleFonts.hankenGrotesk(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'A new store clerk has registered under your account and is waiting for your live authorization.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildRequestRow(Icons.person_outline_rounded, 'Clerk Name', name),
                        const Divider(height: 16),
                        _buildRequestRow(Icons.badge_outlined, 'Employee ID', employeeId.toUpperCase()),
                        const Divider(height: 16),
                        _buildRequestRow(Icons.email_outlined, 'Email Address', email),
                      ],
                    ),
                  ),
                  if (dialogLoading) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(color: AppTheme.primary, minHeight: 3),
                  ],
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: dialogLoading
                            ? null
                            : () async {
                                setDialogState(() => dialogLoading = true);
                                try {
                                  await SupabaseService().updateEmployeeStatus(clerkId, 'rejected');
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Registration for $name rejected.'),
                                        backgroundColor: AppTheme.error,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setDialogState(() => dialogLoading = false);
                                }
                              },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.error),
                          foregroundColor: AppTheme.error,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'Reject',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: dialogLoading
                            ? null
                            : () async {
                                setDialogState(() => dialogLoading = true);
                                try {
                                  await SupabaseService().updateEmployeeStatus(clerkId, 'approved');
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Clerk approved successfully! They can now log in.'),
                                        backgroundColor: AppTheme.primary,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setDialogState(() => dialogLoading = false);
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'Approve',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildRequestRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.onSurfaceVariant),
              ),
              Text(
                value,
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.onSurface),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isProfileLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.surface,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    final navProvider = context.watch<NavigationProvider>();
    final bool isOwner = _role == 'owner';
    
    // Clamp index for employees who only have 3 tabs
    int activeIndex = navProvider.currentIndex;
    if (!isOwner && activeIndex > 2) {
      activeIndex = 2;
    }

    final children = isOwner
        ? [
            BillingScreen(isActive: activeIndex == 0),
            const ProductInventoryScreen(),
            const BillHistoryScreen(),
            const ProfileScreen(),
          ]
        : [
            BillingScreen(isActive: activeIndex == 0),
            const BillHistoryScreen(),
            const ProfileScreen(),
          ];

    return Scaffold(
      body: IndexedStack(
        index: activeIndex,
        children: children,
      ),
      bottomNavigationBar: _buildBottomNav(navProvider, isOwner, activeIndex),
    );
  }

  Widget _buildBottomNav(NavigationProvider nav, bool isOwner, int activeIndex) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: isOwner
                ? [
                    _NavItem(
                      icon: Icons.qr_code_scanner_rounded,
                      label: 'Billing',
                      selected: activeIndex == 0,
                      onTap: () => nav.setIndex(0),
                    ),
                    _NavItem(
                      icon: Icons.inventory_2_rounded,
                      label: 'Products',
                      selected: activeIndex == 1,
                      onTap: () => nav.setIndex(1),
                    ),
                    _NavItem(
                      icon: Icons.history_rounded,
                      label: 'History',
                      selected: activeIndex == 2,
                      onTap: () => nav.setIndex(2),
                    ),
                    _NavItem(
                      icon: Icons.account_circle_rounded,
                      label: 'Profile',
                      selected: activeIndex == 3,
                      onTap: () => nav.setIndex(3),
                    ),
                  ]
                : [
                    _NavItem(
                      icon: Icons.qr_code_scanner_rounded,
                      label: 'Billing',
                      selected: activeIndex == 0,
                      onTap: () => nav.setIndex(0),
                    ),
                    _NavItem(
                      icon: Icons.history_rounded,
                      label: 'History',
                      selected: activeIndex == 1,
                      onTap: () => nav.setIndex(1),
                    ),
                    _NavItem(
                      icon: Icons.account_circle_rounded,
                      label: 'Shift Info',
                      selected: activeIndex == 2,
                      onTap: () => nav.setIndex(2),
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? Colors.white : AppTheme.onSurfaceVariant,
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
