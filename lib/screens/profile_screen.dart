import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/app_theme.dart';
import '../services/supabase_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _supabaseService = SupabaseService();
  Map<String, dynamic>? _profileData;
  bool _isLoading = true;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final data = await _supabaseService.getClientProfile();
    int count = 0;
    if (data != null && data['role'] == 'owner') {
      try {
        final clerks = await _supabaseService.getStoreEmployees();
        count = clerks.where((c) => c['status'] == 'pending').length;
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _profileData = data;
        _pendingCount = count;
        _isLoading = false;
      });
    }
  }

  Future<void> _showEditProfileDialog() async {
    if (_profileData == null) return;

    final nameController = TextEditingController(text: _profileData!['name']);
    final phoneController = TextEditingController(text: _profileData!['phone']);
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Edit Profile Info',
            style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w700),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Name
                Text(
                  'Full Name',
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: nameController,
                  style: GoogleFonts.inter(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Enter full name',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),

                // Phone
                Text(
                  'Contact Number',
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.inter(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Enter 10-digit number',
                    prefixIcon: Icon(Icons.phone_outlined, size: 20),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Phone is required';
                    if (v.trim().length != 10) return 'Must be exactly 10 digits';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: GoogleFonts.inter(color: AppTheme.onSurfaceVariant),
              ),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(context);
                setState(() => _isLoading = true);
                
                await _supabaseService.updateClientProfile(
                  nameController.text.trim(),
                  phoneController.text.trim(),
                );
                
                await _loadProfile();
              },
              child: Text(
                'Save Changes',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleLogout() async {
    final bool isEmployee = _profileData?['role'] == 'employee';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isEmployee ? 'End Active Shift' : 'Confirm Logout',
          style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.w700),
        ),
        content: Text(
          isEmployee
              ? 'Are you sure you want to log out and end your active shift at Shringar Mandir?'
              : 'Are you sure you want to log out of Shringar Mandir?',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppTheme.onSurfaceVariant),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            child: Text(
              'Logout',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _supabaseService.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _supabaseService.currentUser?.email ?? 'Unknown Email';
    final name = _profileData?['name'] ?? 'Client Profile';
    final phone = _profileData?['phone'] ?? 'No contact info';
    
    final bool isEmployee = _profileData?['role'] == 'employee';
    final String employeeId = _profileData?['employee_id'] ?? 'N/A';
    final String ownerEmail = _profileData?['owner_email'] ?? 'N/A';

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text(
          isEmployee ? 'Shift Info' : 'My Profile',
          style: GoogleFonts.hankenGrotesk(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            color: AppTheme.primary,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile Avatar & Card Header
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.primary, width: 2),
                          ),
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor: AppTheme.primary.withOpacity(0.08),
                            child: isEmployee
                                ? const Icon(
                                    Icons.badge_rounded,
                                    size: 48,
                                    color: AppTheme.primary,
                                  )
                                : Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                    style: GoogleFonts.hankenGrotesk(
                                      fontSize: 40,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          name,
                          style: GoogleFonts.hankenGrotesk(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            isEmployee ? 'Active Clerk / Salesman' : 'Shringar Mandir Owner',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Profile Details Card
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: AppTheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: isEmployee
                            ? [
                                _buildDetailRow(
                                  icon: Icons.person_outline_rounded,
                                  title: 'Salesman Name',
                                  value: name,
                                ),
                                const Divider(height: 24),
                                _buildDetailRow(
                                  icon: Icons.badge_outlined,
                                  title: 'Employee ID',
                                  value: employeeId.toUpperCase(),
                                ),
                                const Divider(height: 24),
                                _buildDetailRow(
                                  icon: Icons.store_outlined,
                                  title: 'Associated Shop',
                                  value: 'Shringar Mandir',
                                ),
                                const Divider(height: 24),
                                _buildDetailRow(
                                  icon: Icons.email_outlined,
                                  title: 'Employee Email',
                                  value: email,
                                ),
                                const Divider(height: 24),
                                _buildDetailRow(
                                  icon: Icons.alternate_email_rounded,
                                  title: 'Owner Reference Email',
                                  value: ownerEmail,
                                ),
                              ]
                            : [
                                _buildDetailRow(
                                  icon: Icons.person_outline_rounded,
                                  title: 'Owner Name',
                                  value: name,
                                ),
                                const Divider(height: 24),
                                _buildDetailRow(
                                  icon: Icons.email_outlined,
                                  title: 'Email Address',
                                  value: email,
                                ),
                                const Divider(height: 24),
                                _buildDetailRow(
                                  icon: Icons.phone_outlined,
                                  title: 'Contact Number',
                                  value: phone,
                                ),
                              ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Actions Section
                  if (!isEmployee) ...[
                    FilledButton.icon(
                      onPressed: _showEditProfileDialog,
                      icon: const Icon(Icons.edit_rounded, size: 20, color: Colors.white),
                      label: Text(
                        'Edit Profile Information',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () async {
                        await _showManageEmployeesDialog();
                        await _loadProfile();
                      },
                      icon: const Icon(Icons.people_outline_rounded, size: 20, color: Colors.white),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Authorize Store Employees',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                          if (_pendingCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.error,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$_pendingCount Pending',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: _handleLogout,
                    icon: const Icon(Icons.logout_rounded, size: 20, color: AppTheme.error),
                    label: Text(
                      isEmployee ? 'End Active Shift' : 'Logout of Portal',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppTheme.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.error),
                      foregroundColor: AppTheme.error,
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _showManageEmployeesDialog() async {
    List<Map<String, dynamic>> preAuthList = [];
    List<Map<String, dynamic>> registeredClerks = [];
    bool dialogLoading = true;
    bool isInitialized = false;
    
    // Add/Form controller state
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final idCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    bool showAddForm = false;

    await showDialog(
      context: context,
      builder: (context) {
        return DefaultTabController(
          length: 2,
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              
              // Helper to fetch list
              Future<void> loadDashboardData() async {
                setDialogState(() => dialogLoading = true);
                final pList = await _supabaseService.getAuthorizedEmployees();
                final rList = await _supabaseService.getStoreEmployees();
                setDialogState(() {
                  preAuthList = pList;
                  registeredClerks = rList;
                  dialogLoading = false;
                });
              }

              // Load on first build exactly once
              if (!isInitialized) {
                isInitialized = true;
                loadDashboardData();
              }

              final pendingCount = registeredClerks.where((c) => c['status'] == 'pending').length;

              return AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Store Clerk Control',
                      style: GoogleFonts.hankenGrotesk(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, color: AppTheme.primary, size: 22),
                      onPressed: loadDashboardData,
                    ),
                  ],
                ),
                contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                content: SizedBox(
                  width: 420,
                  height: 480,
                  child: Column(
                    children: [
                      TabBar(
                        labelColor: AppTheme.primary,
                        unselectedLabelColor: AppTheme.onSurfaceVariant,
                        indicatorColor: AppTheme.primary,
                        labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                        tabs: [
                          const Tab(text: '1. Authorized Keys'),
                          Tab(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('2. Live Approvals'),
                                if (pendingCount > 0) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.error,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '$pendingCount',
                                      style: GoogleFonts.inter(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (dialogLoading)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 6),
                          child: LinearProgressIndicator(color: AppTheme.primary, minHeight: 2),
                        )
                      else
                        const SizedBox(height: 8),
                      Expanded(
                        child: TabBarView(
                          children: [
                            // TAB 1: PRE-AUTHORIZATIONS
                            showAddForm
                                ? Form(
                                    key: formKey,
                                    child: SingleChildScrollView(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Text(
                                                      'Generate Salesman Login Key',
                                                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.onSurfaceVariant),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                                                      onPressed: () => setDialogState(() => showAddForm = false),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                TextFormField(
                                                  controller: idCtrl,
                                                  decoration: const InputDecoration(
                                                    hintText: 'Assign Employee ID (e.g. SM001)',
                                                    prefixIcon: Icon(Icons.badge_outlined, size: 20),
                                                  ),
                                                  validator: (v) => v == null || v.trim().isEmpty ? 'Employee ID is required' : null,
                                                ),
                                                const SizedBox(height: 10),
                                                TextFormField(
                                                  controller: emailCtrl,
                                                  decoration: const InputDecoration(
                                                    hintText: 'Salesman Email Address',
                                                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                                                  ),
                                                  validator: (v) {
                                                    if (v == null || v.trim().isEmpty) return 'Email is required';
                                                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v.trim())) {
                                                      return 'Invalid email';
                                                    }
                                                    return null;
                                                  },
                                                ),
                                                const SizedBox(height: 16),
                                                FilledButton(
                                                  child: Text('Generate & Authorize', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white)),
                                                  onPressed: () async {
                                                    if (!formKey.currentState!.validate()) return;
                                                    setDialogState(() => dialogLoading = true);
                                                    try {
                                                      await _supabaseService.addAuthorizedEmployee(
                                                        employeeId: idCtrl.text.trim(),
                                                        email: emailCtrl.text.trim(),
                                                      );
                                                      idCtrl.clear();
                                                      emailCtrl.clear();
                                                      setDialogState(() {
                                                        showAddForm = false;
                                                      });
                                                      loadDashboardData();
                                                    } catch (e) {
                                                      setDialogState(() => dialogLoading = false);
                                                      ScaffoldMessenger.of(context).showSnackBar(
                                                        SnackBar(
                                                          content: Text('Failed to generate key: $e'),
                                                          backgroundColor: AppTheme.error,
                                                        ),
                                                      );
                                                    }
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      : preAuthList.isEmpty
                                          ? Center(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  const Icon(Icons.key_rounded, size: 44, color: AppTheme.outline),
                                                  const SizedBox(height: 12),
                                                  Text(
                                                    'No login keys generated yet.',
                                                    style: GoogleFonts.inter(fontSize: 13, color: AppTheme.onSurfaceVariant),
                                                  ),
                                                  const SizedBox(height: 12),
                                                  TextButton.icon(
                                                    icon: const Icon(Icons.add_rounded),
                                                    label: const Text('Generate Login Key'),
                                                    onPressed: () {
                                                      setDialogState(() {
                                                        showAddForm = true;
                                                      });
                                                    },
                                                  ),
                                                ],
                                              ),
                                            )
                                          : Column(
                                              children: [
                                                Align(
                                                  alignment: Alignment.centerRight,
                                                  child: TextButton.icon(
                                                    icon: const Icon(Icons.add_rounded, size: 18),
                                                    label: const Text('Generate Key'),
                                                    onPressed: () => setDialogState(() => showAddForm = true),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: ListView.builder(
                                                    itemCount: preAuthList.length,
                                                    itemBuilder: (context, index) {
                                                      final emp = preAuthList[index];
                                                      return Card(
                                                        margin: const EdgeInsets.only(bottom: 8),
                                                        child: ListTile(
                                                          leading: const CircleAvatar(
                                                            backgroundColor: AppTheme.surfaceContainerLow,
                                                            child: Icon(Icons.vpn_key_outlined, color: AppTheme.primary, size: 18),
                                                          ),
                                                          title: Text('Key: ${(emp['employee_id'] ?? '').toString().toUpperCase()}', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                                                          subtitle: Text(
                                                            'Email: ${emp['email']}',
                                                            style: GoogleFonts.inter(fontSize: 11, height: 1.3),
                                                          ),
                                                          trailing: IconButton(
                                                            icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.error, size: 18),
                                                            onPressed: () async {
                                                              setDialogState(() => dialogLoading = true);
                                                              try {
                                                                await _supabaseService.deleteAuthorizedEmployee(emp['id']);
                                                                loadDashboardData();
                                                              } catch (e) {
                                                                setDialogState(() => dialogLoading = false);
                                                              }
                                                            },
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ],
                                            ),

                                  // TAB 2: LIVE APPROVALS
                                  registeredClerks.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.people_outline_rounded, size: 44, color: AppTheme.outline),
                                              const SizedBox(height: 12),
                                              Text(
                                                'No clerks have registered yet.',
                                                style: GoogleFonts.inter(fontSize: 13, color: AppTheme.onSurfaceVariant),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: registeredClerks.length,
                                          itemBuilder: (context, index) {
                                            final clerk = registeredClerks[index];
                                            final String status = clerk['status']?.toString() ?? 'pending';
                                            final isPending = status == 'pending';
                                            final isRejected = status == 'rejected';

                                            return Card(
                                              margin: const EdgeInsets.only(bottom: 8),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                side: BorderSide(
                                                  color: isPending
                                                      ? AppTheme.error.withOpacity(0.2)
                                                      : isRejected
                                                          ? AppTheme.outline
                                                          : AppTheme.primary.withOpacity(0.2),
                                                ),
                                              ),
                                              child: Column(
                                                children: [
                                                  ListTile(
                                                    leading: CircleAvatar(
                                                      backgroundColor: isPending
                                                          ? AppTheme.error.withOpacity(0.1)
                                                          : isRejected
                                                              ? AppTheme.surfaceContainerLow
                                                              : AppTheme.primary.withOpacity(0.1),
                                                      child: Icon(
                                                        isPending
                                                            ? Icons.notifications_active_outlined
                                                            : isRejected
                                                                ? Icons.block_flipped
                                                                : Icons.check_circle_outline_rounded,
                                                        color: isPending
                                                            ? AppTheme.error
                                                            : isRejected
                                                                ? AppTheme.outline
                                                                : AppTheme.primary,
                                                        size: 20,
                                                      ),
                                                    ),
                                                    title: Text(clerk['name'] ?? '', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                                                    subtitle: Text(
                                                      'ID: ${(clerk['employee_id'] ?? '').toString().toUpperCase()}\nEmail: ${clerk['email']}',
                                                      style: GoogleFonts.inter(fontSize: 11, height: 1.3),
                                                    ),
                                                    trailing: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: isPending
                                                            ? AppTheme.error.withOpacity(0.1)
                                                            : isRejected
                                                                ? AppTheme.surfaceContainerLowest
                                                                : AppTheme.primary.withOpacity(0.1),
                                                        borderRadius: BorderRadius.circular(99),
                                                      ),
                                                      child: Text(
                                                        status.toUpperCase(),
                                                        style: GoogleFonts.inter(
                                                          fontSize: 9,
                                                          fontWeight: FontWeight.bold,
                                                          color: isPending
                                                              ? AppTheme.error
                                                              : isRejected
                                                                  ? AppTheme.outline
                                                                  : AppTheme.primary,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  if (isPending) ...[
                                                    const Divider(height: 1),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                      child: Row(
                                                        mainAxisAlignment: MainAxisAlignment.end,
                                                        children: [
                                                          TextButton.icon(
                                                            icon: const Icon(Icons.close_rounded, size: 16, color: AppTheme.error),
                                                            label: Text('Reject', style: GoogleFonts.inter(color: AppTheme.error, fontSize: 12, fontWeight: FontWeight.w600)),
                                                            onPressed: () async {
                                                              setDialogState(() => dialogLoading = true);
                                                              try {
                                                                await _supabaseService.updateEmployeeStatus(clerk['id'], 'rejected');
                                                                loadDashboardData();
                                                              } catch (e) {
                                                                setDialogState(() => dialogLoading = false);
                                                              }
                                                            },
                                                          ),
                                                          const SizedBox(width: 8),
                                                          FilledButton.icon(
                                                            icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                                                            label: Text('Approve', style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                                                            style: FilledButton.styleFrom(
                                                              backgroundColor: AppTheme.primary,
                                                              minimumSize: const Size(80, 32),
                                                              padding: const EdgeInsets.symmetric(horizontal: 12),
                                                            ),
                                                            onPressed: () async {
                                                              setDialogState(() => dialogLoading = true);
                                                              try {
                                                                await _supabaseService.updateEmployeeStatus(clerk['id'], 'approved');
                                                                loadDashboardData();
                                                              } catch (e) {
                                                                setDialogState(() => dialogLoading = false);
                                                              }
                                                            },
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ] else ...[
                                                    const Divider(height: 1),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                      child: Row(
                                                        mainAxisAlignment: MainAxisAlignment.end,
                                                        children: [
                                                          TextButton.icon(
                                                            icon: const Icon(Icons.remove_circle_outline_rounded, size: 14, color: AppTheme.error),
                                                            label: Text('Revoke Salesman', style: GoogleFonts.inter(color: AppTheme.error, fontSize: 11)),
                                                            onPressed: () async {
                                                              setDialogState(() => dialogLoading = true);
                                                              try {
                                                                await _supabaseService.deleteEmployee(clerk['id']);
                                                                loadDashboardData();
                                                              } catch (e) {
                                                                setDialogState(() => dialogLoading = false);
                                                              }
                                                            },
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Close',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppTheme.onSurfaceVariant),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: AppTheme.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
