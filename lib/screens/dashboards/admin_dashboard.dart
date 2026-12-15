import '../../widgets/profile_photo_button.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stocklink_icon_tile.dart';

import '../../theme/app_theme.dart';
import '../../core/app_constants.dart';
import '../../core/formatters.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/demerit_service.dart';
import '../../services/fleet_service.dart';
import '../fleet/fleet_management_screen.dart';
import '../shared/conduct_reports_screen.dart';
import '../../services/audit_service.dart';

class AdminDashboard extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onLogout;

  const AdminDashboard({
    super.key,
    this.onBack,
    this.onLogout,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();
  final DemeritService _demeritService = DemeritService();
  final FleetService _fleetService = FleetService();

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _roleFilter = 'All';
  String _cityFilter = 'All';
  String _statusFilter = 'All';

  final _auditService = AuditService();
  late var _auditStream = _auditService.watchRecent();
  late var _fleetStream = _fleetService.watchFleetVehicles();
  bool _refreshingCloudAccess = false;
  String _auditQuery = '';

  static const Color _background = Color(0xFFF2F7F7);
  static const Color _navy = Color(0xFF102D46);
  static const Color _blue = Color(0xFF006D69);
  static const Color _teal = Color(0xFF00766F);
  static const Color _border = Color(0xFFE7ECF4);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  Future<void> _refreshCloudAccess({bool sendVerification = false}) async {
    if (_refreshingCloudAccess) return;
    setState(() => _refreshingCloudAccess = true);
    try {
      final auth = FirebaseAuth.instance;
      await auth.currentUser?.reload();
      final user = auth.currentUser;
      if (user == null) throw StateError('Sign in with your administrator account.');
      if (sendVerification && !user.emailVerified) {
        await user.sendEmailVerification();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Verification email sent. Open the link, then retry access.'),
          ));
        }
        return;
      }
      await user.getIdToken(true);
      if (mounted) {
        setState(() {
          _fleetStream = _fleetService.watchFleetVehicles();
          _auditStream = _auditService.watchRecent();
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to refresh cloud access: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshingCloudAccess = false);
    }
  }

  Widget _cloudError(String title, Object? error) {
    if (error is! FirebaseException || error.code != 'permission-denied') {
      return _emptyState('$title: $error', Icons.cloud_off);
    }
    final user = FirebaseAuth.instance.currentUser;
    final canVerify = user?.email == 'admin@stocklink.com' && !user!.emailVerified;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _emptyState(
          '$title. Firestore requires trusted administrator access.',
          Icons.cloud_off,
        ),
        if (canVerify)
          TextButton(
            onPressed: _refreshingCloudAccess
                ? null
                : () => _refreshCloudAccess(sendVerification: true),
            child: const Text('Send admin verification email'),
          ),
        TextButton(
          onPressed: _refreshingCloudAccess ? null : _refreshCloudAccess,
          child: const Text('Retry cloud access'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _logAdminAction(String action, String details) async {
    try {
      await _auditService.record(action, details);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action saved, but audit recording failed: $error')),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // DESIGN HELPERS
  // ---------------------------------------------------------------------------

  Widget _pageCard({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(18),
    Color? color,
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: .035),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionHeading(
      String title,
      String subtitle, {
        IconData icon = Icons.dashboard_rounded,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: _blue.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: _blue, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: _navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    final compact = MediaQuery.sizeOf(context).width < 560;
    if (compact) {
      return _pageCard(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 4),
            Text(value, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _navy)),
            Text(title, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
            if (subtitle != null) Text(subtitle, textAlign: TextAlign.center),
          ],
        ),
      );
    }
    return _pageCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 20,
                      color: _navy,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppTheme.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _responsiveStatCards(List<Widget> cards) {
    if (cards.length == 3) {
      return EqualWidthStrip(minimumWidth: 90, children: cards);
    }
    return ResponsiveTiles(minimumTileWidth: 140, children: cards);
  }

  Widget _statusBadge(String status) {
    final normalized = status.toLowerCase();

    final Color color;
    final Color background;

    if (normalized == 'approved' || normalized == 'return_approved') {
      color = AppTheme.success;
      background = const Color(0xFFECFDF5);
    } else if (normalized == 'pending' ||
        normalized == 'pending_investigation' ||
        normalized == 'warning') {
      color = AppTheme.warning;
      background = const Color(0xFFFFF7E6);
    } else if (normalized == 'active') {
      color = _teal;
      background = const Color(0xFFE6FFFB);
    } else {
      color = AppTheme.error;
      background = const Color(0xFFFEF2F2);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 118),
        child: Text(
          status.replaceAll('_', ' ').toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: TextStyle(
            color: color,
            fontSize: 9.5,
            fontWeight: FontWeight.w900,
            letterSpacing: .3,
          ),
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback onPressed,
    IconData? icon,
    Color color = _blue,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.arrow_forward_rounded, size: 15),
      label: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
    );
  }

  Widget _outlineButton({
    required String label,
    required VoidCallback onPressed,
    IconData? icon,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.visibility_outlined, size: 15),
      label: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: _blue,
        side: BorderSide(color: _blue.withValues(alpha: .35)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
    );
  }
  Widget _emptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 45, color: Colors.blueGrey.shade200),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MAIN HEADER AND NAVIGATION
  // ---------------------------------------------------------------------------


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: NestedScrollView(
          floatHeaderSlivers: false,

          // Header and navigation will scroll away.
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverToBoxAdapter(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeader(),
                    _buildNavigation(),
                  ],
                ),
              ),
            ];
          },

          // Dashboard tabs.
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildApplicationsTab(),
              _buildReturnsTab(),
              _buildDemeritsTab(),
              _buildFleetTrackingTab(),
              _buildAuditLogsTab(),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 17, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF102D46),
            Color(0xFF14465A),
            Color(0xFF006D69),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(25),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 5,
            top: -35,
            child: Icon(
              Icons.admin_panel_settings_rounded,
              size: 145,
              color: Colors.white.withValues(alpha: .055),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (widget.onBack != null)
                    IconButton(
                      onPressed: widget.onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                  const ProfilePhotoButton(radius: 21),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STOCKLINK',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            letterSpacing: 1.5,
                          ),
                        ),
                        Text(
                          'ADMINISTRATION PORTAL',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                            letterSpacing: 1.3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Logout',
                    onPressed: () => _confirmLogout(context),
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Control Center',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Manage businesses, users, disputes and platform activity.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .78),
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .13),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .18),
                  ),
                ),
                child: const Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    Icons.circle,
                      size: 8,
                      color: Color(0xFF5DF2B1),
                    ),
                    SizedBox(width: 7),
                    Text(
                      'ADMIN SESSION ACTIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavigation() => AdminNavigation(controller: _tabController);

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppTheme.error),
            SizedBox(width: 9),
            Text(
              'Confirm Logout',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: _navy,
              ),
            ),
          ],
        ),
        content: const Text(
          'Are you sure you want to logout from your StockLink Admin account?',
          style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              if (widget.onLogout != null) {
                widget.onLogout!();
              } else {
                widget.onBack?.call();
              }
            },
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // USER ACCOUNT ACTIONS
  // ---------------------------------------------------------------------------

  void _showRejectionReasonDialog(AppUser user) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.gavel_rounded, color: AppTheme.error),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Reject / Block Business',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specify the rejection or blocking reason.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: AppTheme.inputDecoration(
                hintText: 'Enter specific reason details...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final reason = reasonController.text.trim();

              if (reason.isEmpty) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Please enter a reason.')),
                );
                return;
              }

              Navigator.pop(ctx);

              try {
                await _authService.updateUserApprovalWithReason(
                  user.uid,
                  'rejected',
                  reason,
                );

                await _logAdminAction(
                  'ACCOUNT_REJECTED',
                  'Rejected/blocked account for ${user.businessName} (Reason: $reason)',
                );

                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      'Account rejected/blocked for ${user.businessName}.',
                    ),
                    backgroundColor: AppTheme.error,
                  ),
                );
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Error updating status: $e')),
                );
              }
            },
            child: const Text('Confirm Rejection'),
          ),
        ],
      ),
    );
  }

  void _showDocumentPreview(String title, String url) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
        ),
        content: SizedBox(
          width: MediaQuery.of(ctx).size.width * 0.78,
          height: MediaQuery.of(ctx).size.height * 0.52,
          child: url.isEmpty
              ? const Center(child: Text('No document image uploaded.'))
              : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            placeholder: (_, __) => const Center(
              child: CircularProgressIndicator(),
            ),
            errorWidget: (_, __, ___) => const Center(
              child: Text('Failed to load document image.'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showEditUserModal(AppUser user) {
    final nameController = TextEditingController(text: user.displayName);
    final businessController = TextEditingController(text: user.businessName);
    final phoneController = TextEditingController(text: user.phone);
    final cityController = TextEditingController(text: user.city);
    final addressController = TextEditingController(text: user.address);

    String selectedRole = AppConstants.roles.contains(user.role)
        ? user.role
        : 'shopkeeper';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Edit User Account',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
          ),
          content: SizedBox(
            width: MediaQuery.of(ctx).size.width * 0.82,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dialogField('Display Name', nameController, 'Full Name'),
                  _dialogField(
                    'Business / Store Name',
                    businessController,
                    'Business Name',
                  ),
                  _dialogField('Phone Number', phoneController, 'Phone'),
                  _dialogField('City', cityController, 'City'),
                  _dialogField('Address', addressController, 'Address'),
                  const Text(
                    'Role',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selectedRole,
                    items: AppConstants.roles
                        .map(
                          (r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.toUpperCase()),
                      ),
                    )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedRole = value);
                      }
                    },
                    decoration: AppTheme.inputDecoration(
                      hintText: 'Select role',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.save_rounded, size: 16),
              label: const Text('Save Changes'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(ctx);

                try {
                  await _authService.updateUserDetails(
                    uid: user.uid,
                    displayName: nameController.text.trim(),
                    businessName: businessController.text.trim(),
                    phone: phoneController.text.trim(),
                    city: cityController.text.trim(),
                    role: selectedRole,
                    updatedAddress: addressController.text.trim() != user.address ||
                            cityController.text.trim() != user.city
                        ? addressController.text.trim()
                        : null,
                  );

                  await _logAdminAction(
                    'USER_UPDATED',
                    'Updated details for user ${user.email} (Role: $selectedRole)',
                  );

                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('User account updated successfully!'),
                      backgroundColor: AppTheme.success,
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Error updating user: $e'),
                      backgroundColor: AppTheme.error,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField(
      String label,
      TextEditingController controller,
      String hint,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          TextField(
            controller: controller,
            decoration: AppTheme.inputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }

  void _showAccountDetailsModal(AppUser user) {
    final docs = <Map<String, String>>[];

    if (user.form29Url.isNotEmpty) {
      docs.add({'name': 'Form 29', 'url': user.form29Url});
    }
    if (user.pswWebocUrl.isNotEmpty) {
      docs.add({'name': 'PSW / WeBOC', 'url': user.pswWebocUrl});
    }
    if (user.companyLogoUrl.isNotEmpty) {
      docs.add({'name': 'Company Logo', 'url': user.companyLogoUrl});
    }
    if (user.companyDocumentUrl.isNotEmpty) {
      docs.add({'name': 'Company FBR Document', 'url': user.companyDocumentUrl});
    }
    if (user.shopImageUrl.isNotEmpty) {
      docs.add({'name': 'Shop / Store Photo', 'url': user.shopImageUrl});
    }
    if (user.cnicFrontUrl.isNotEmpty) {
      docs.add({'name': 'CNIC Front', 'url': user.cnicFrontUrl});
    }
    if (user.cnicBackUrl.isNotEmpty) {
      docs.add({'name': 'CNIC Back', 'url': user.cnicBackUrl});
    }
    if (user.drivingLicenseUrl.isNotEmpty) {
      docs.add({'name': 'Driving License / Permit', 'url': user.drivingLicenseUrl});
    }
    if (user.vehicleImageUrl.isNotEmpty) {
      docs.add({'name': 'Vehicle Photo', 'url': user.vehicleImageUrl});
    }
    if (user.tradeLicenseUrl.isNotEmpty) {
      docs.add({'name': 'Trade / SECP License', 'url': user.tradeLicenseUrl});
    }
    if (user.taxDocUrl.isNotEmpty) {
      docs.add({'name': 'Tax Document / IBAN', 'url': user.taxDocUrl});
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AccountAuditDialog(
        title: Row(
          children: [
            const Icon(Icons.verified_user_rounded, color: _blue),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.businessName.isNotEmpty
                        ? user.businessName
                        : user.displayName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: _navy,
                    ),
                  ),
                  Text(
                    'Account Audit • UID: ${user.uid}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statusBadge(user.approvalStatus),
            const SizedBox(height: 13),
            if ((user.approvalStatus == 'rejected' ||
                user.approvalStatus == 'blocked') &&
                user.rejectionReason.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Reason: ${user.rejectionReason}',
                  style: const TextStyle(
                    color: Color(0xFFB91C1C),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const Text(
              'Business & Contact Information',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: _navy,
              ),
            ),
            const SizedBox(height: 10),
            _buildDetailRow('Owner Name', user.displayName),
            _buildDetailRow('Business Name', user.businessName),
            _buildDetailRow('Email Address', user.email),
            _buildDetailRow('Phone Number', user.phone),
            _buildDetailRow('Registered City', user.city),
            _buildDetailRow('Role', user.role.toUpperCase()),
            if (user.vehicleNumber.isNotEmpty)
              _buildDetailRow('Vehicle Number', user.vehicleNumber),
            if (user.vehicleModel.isNotEmpty)
              _buildDetailRow('Vehicle Model', user.vehicleModel),
            const Divider(height: 25),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Verification Documents',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: _navy,
                    ),
                  ),
                ),
                Text(
                  '${docs.length} files',
                  style: const TextStyle(
                    fontSize: 11,
                    color: _blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (docs.isEmpty)
              const Text(
                'No verification documents uploaded.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ...docs.map(
                  (doc) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.description_rounded,
                      color: _blue,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        doc['name']!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showDocumentPreview(
                        doc['name']!,
                        doc['url']!,
                      ),
                      icon: const Icon(Icons.visibility_rounded, size: 15),
                      label: const Text('Preview'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (user.approvalStatus != 'approved')
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.success,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(dialogContext);

                try {
                  await _authService.updateUserApproval(user.uid, 'approved');
                  await _logAdminAction(
                    'ACCOUNT_APPROVED',
                    'Approved account for ${user.businessName}',
                  );

                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Approved ${user.businessName}.'),
                      backgroundColor: AppTheme.success,
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              },
              icon: const Icon(Icons.check_rounded, size: 15),
              label: const Text('Approve'),
            ),
          if (user.approvalStatus != 'rejected')
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.warning,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                _showRejectionReasonDialog(user);
              },
              icon: const Icon(Icons.block_rounded, size: 15),
              label: const Text('Reject / Block'),
            ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _showEditUserModal(user);
            },
            icon: const Icon(Icons.edit_rounded, size: 15),
            label: const Text('Edit'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);

              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Account Permanently'),
                  content: Text(
                    'Are you sure you want to delete ${user.businessName} (${user.email})? This action cannot be undone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.error,
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );

              if (confirm == true && mounted && dialogContext.mounted) {
                Navigator.pop(dialogContext);

                try {
                  await _authService.deleteUserAccountByAdmin(user.uid);
                  await _logAdminAction(
                    'ACCOUNT_DELETED',
                    'Deleted account for ${user.businessName} (${user.email})',
                  );

                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Account deleted permanently.'),
                      backgroundColor: AppTheme.error,
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error deleting account: $e')),
                  );
                }
              }
            },
            icon: const Icon(Icons.delete_forever_rounded, size: 15),
            label: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ResponsivePair(
        minimumWidth: 280,
        leadingWidth: 108,
        leading: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textMuted,
          ),
        ),
        trailing: Text(
          value.isEmpty ? 'Not provided' : value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: APPLICATIONS AND USERS
  // ---------------------------------------------------------------------------

  Widget _buildApplicationsTab() {
    return StreamBuilder<List<AppUser>>(
      stream: _authService.watchAllUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _emptyState(
            'Unable to load user accounts.\n${snapshot.error}',
            Icons.cloud_off_rounded,
          );
        }

        final users = snapshot.data ?? [];

        final pendingCount =
            users.where((u) => u.approvalStatus == 'pending').length;
        final approvedCount =
            users.where((u) => u.approvalStatus == 'approved').length;
        final rejectedCount = users.where(
              (u) =>
          u.approvalStatus == 'rejected' ||
              u.approvalStatus == 'blocked',
        ).length;

        final filtered = users.where((user) {
          final query = _searchQuery.toLowerCase();

          final matchesSearch =
              user.businessName.toLowerCase().contains(query) ||
                  user.displayName.toLowerCase().contains(query) ||
                  user.email.toLowerCase().contains(query);

          final matchesRole = _roleFilter == 'All' ||
              user.role.toLowerCase() == _roleFilter.toLowerCase();

          final matchesCity =
              _cityFilter == 'All' || user.city == _cityFilter;

          final matchesStatus = _statusFilter == 'All' ||
              user.approvalStatus.toLowerCase() ==
                  _statusFilter.toLowerCase() ||
              (_statusFilter.toLowerCase() == 'rejected' &&
                  (user.approvalStatus == 'rejected' ||
                      user.approvalStatus == 'blocked'));

          return matchesSearch &&
              matchesRole &&
              matchesCity &&
              matchesStatus;
        }).toList();

        return ListView(
          padding: EdgeInsets.symmetric(horizontal: phoneGutter(context)).copyWith(top: 8, bottom: 40),
          children: [
            _sectionHeading(
              'Applications & Users',
              'Review and manage registered StockLink accounts.',
              icon: Icons.people_alt_rounded,
            ),
            _responsiveStatCards([
              _statCard(
                title: 'Total Users',
                value: '${users.length}',
                icon: Icons.people_alt_rounded,
                color: _blue,
              ),
              _statCard(
                title: 'Pending',
                value: '$pendingCount',
                icon: Icons.hourglass_top_rounded,
                color: Colors.orange,
              ),
              _statCard(
                title: 'Approved',
                value: '$approvedCount',
                icon: Icons.verified_rounded,
                color: AppTheme.success,
              ),
              _statCard(
                title: 'Rejected / Blocked',
                value: '$rejectedCount',
                icon: Icons.block_rounded,
                color: AppTheme.error,
              ),
            ]),
            const SizedBox(height: 10),
            _pageCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search accounts',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _blue,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                              setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                          : null,
                      filled: true,
                      fillColor: _background,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  EqualWidthStrip(
                      children: [
                        _filterDropdown(
                          label: 'Role',
                          value: _roleFilter,
                          values: [
                            'All',
                            'Company',
                            'Wholesaler',
                            'Shopkeeper',
                            'Transporter',
                            'Admin',
                          ],
                          onChanged: (v) =>
                              setState(() => _roleFilter = v),
                        ),
                        _filterDropdown(
                          label: 'City',
                          value: _cityFilter,
                          values: [
                            'All',
                            'Islamabad',
                            'Lahore',
                            'Karachi',
                            'Rawalpindi',
                          ],
                          onChanged: (v) =>
                              setState(() => _cityFilter = v),
                        ),
                        _filterDropdown(
                          label: 'Status',
                          value: _statusFilter,
                          values: [
                            'All',
                            'Pending',
                            'Approved',
                            'Rejected',
                          ],
                          onChanged: (v) =>
                              setState(() => _statusFilter = v),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowSpacing: 6,
              children: [
                const Text(
                  'Registered Accounts',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _navy,
                  ),
                ),

                _statusBadge('${filtered.length} RESULTS'),
              ],
            ),
            const SizedBox(height: 9),
            if (filtered.isEmpty)
              _emptyState(
                'No user accounts match your search or filters.',
                Icons.person_search_rounded,
              )
            else
              for (final user in filtered) _userCard(user),
          ],
        );
      },
    );
  }

  Widget _filterDropdown({
    required String label,
    required String value,
    required List<String> values,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          iconSize: 18,
          menuWidth: 180,
          itemHeight: null,
          selectedItemBuilder: (context) => [
            for (final item in values)
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(color: AppTheme.textMuted)),
                    Text(item, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
          ],
          style: const TextStyle(
            color: _navy,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          items: values
              .map(
                (item) => DropdownMenuItem(
              value: item,
              child: Text(item),
            ),
          )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  Widget _userCard(AppUser user) {
    final isPending = user.approvalStatus == 'pending';
    final isApproved = user.approvalStatus == 'approved';

    final Color accent = isPending
        ? AppTheme.warning
        : isApproved
        ? AppTheme.success
        : AppTheme.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      child: _pageCard(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ResponsivePair(
              minimumWidth: 320,
              leading: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 45,
                    width: 45,
                    decoration: BoxDecoration(
                      color: _blue.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.business_rounded,
                      color: _blue,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.businessName.isNotEmpty
                              ? user.businessName
                              : user.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${user.role.toUpperCase()} • ${user.email}',

                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              trailing: _statusBadge(user.approvalStatus),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _background,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Wrap(
                spacing: 15,
                runSpacing: 7,
                children: [
                  _smallInfo(Icons.location_on_outlined, user.city),
                  _smallInfo(Icons.phone_outlined, user.phone),
                ],
              ),
            ),
            if ((user.approvalStatus == 'rejected' ||
                user.approvalStatus == 'blocked') &&
                user.rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 9),
              Text(
                'Reason: ${user.rejectionReason}',
                style: const TextStyle(
                  color: AppTheme.error,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 12),
            CardActions(
              minimumWidth: 144,
              children: [
                _outlineButton(
                  label: 'Audit & Documents',
                  icon: Icons.description_outlined,
                  onPressed: () => _showAccountDetailsModal(user),
                ),
                _outlineButton(
                  label: 'Edit',
                  icon: Icons.edit_outlined,
                  onPressed: () => _showEditUserModal(user),
                ),
                if (!isApproved)
                  _primaryButton(
                    label: 'Approve',
                    icon: Icons.check_circle_outline_rounded,
                    color: AppTheme.success,
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await _authService.updateUserApproval(
                          user.uid,
                          'approved',
                        );
                        await _logAdminAction(
                          'ACCOUNT_APPROVED',
                          'Approved account for ${user.businessName}',
                        );
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Approved ${user.businessName}!'),
                            backgroundColor: AppTheme.success,
                          ),
                        );
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Error approving user: $e'),
                            backgroundColor: AppTheme.error,
                          ),
                        );
                      }
                    },
                  ),
                if (user.approvalStatus != 'rejected')
                  _primaryButton(
                    label: 'Reject / Block',
                    icon: Icons.block_rounded,
                    color: AppTheme.warning,
                    onPressed: () => _showRejectionReasonDialog(user),
                  ),
              ],
            ),
            Container(
              height: 3,
              margin: const EdgeInsets.only(top: 13),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .65),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallInfo(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppTheme.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value.isEmpty ? 'Not provided' : value,
            softWrap: true,
            overflow: TextOverflow.visible,
            style: const TextStyle(
              fontSize: 10.5,
              color: _navy,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: RETURNS AND FRAUD
  // ---------------------------------------------------------------------------

  Widget _buildReturnsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('disputes').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        final total = docs.length;
        final pending = docs.where((d) => (d.data() as Map)['status'] == 'PENDING_INVESTIGATION').length;
        final approved = docs.where((d) => (d.data() as Map)['status'] == 'RETURN_APPROVED').length;

        return ListView(
          padding: const EdgeInsets.all(15),
          children: [
              _sectionHeading(
                'Returns & Fraud Investigation',
                'Review return requests and open the fraud and conduct queue.',
                icon: Icons.assignment_return_rounded,
              ),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => const ConductReviewScreen()),
                ),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Review fraud and conduct reports'),
              ),
              const SizedBox(height: 12),
              _responsiveStatCards([
                _statCard(
                  title: 'Total Requests',
                  value: '$total',
                  icon: Icons.receipt_long_rounded,
                  color: _blue,
                ),
                _statCard(
                  title: 'Pending',
                  value: '$pending',
                  icon: Icons.pending_actions_rounded,
                  color: Colors.orange,
                ),
                _statCard(
                  title: 'Approved',
                  value: '$approved',
                  icon: Icons.check_circle_rounded,
                  color: AppTheme.success,
                ),
              ]),
              const SizedBox(height: 14),
              const Text(
                'Return Requests & Fraud Claims',
                style: TextStyle(
                  color: _navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              if (docs.isEmpty)
                _emptyState(
                  'No return requests or disputes reported yet.',
                  Icons.assignment_turned_in_outlined,
                )
              else
                for (final doc in docs)
                  _returnDocCard(doc.id, doc.data() as Map<String, dynamic>),
          ],
        );
      },
    );
  }

  Widget _returnDocCard(String docId, Map<String, dynamic> data) {
    final requestId = data['requestId'] as String? ?? 'RET-0000';
    final orderId = data['orderId'] as String? ?? 'ORD-000';
    final productName = data['productName'] as String? ?? 'Hardware Product';
    final requesterName = data['requesterName'] as String? ?? 'User';
    final requesterRole = data['requesterRole'] as String? ?? 'Shopkeeper';
    final targetSupplier = data['targetSupplier'] as String? ?? 'Supplier';
    final amount = (data['amount'] as num? ?? 45000.0).toDouble();
    final reason = data['reason'] as String? ?? 'Defective item';
    final status = data['status'] as String? ?? 'PENDING_INVESTIGATION';
    final isPending = status == 'PENDING_INVESTIGATION';
    final isApproved = status == 'RETURN_APPROVED';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _pageCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 39,
                  width: 39,
                  decoration: BoxDecoration(
                    color: _blue.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.assignment_return_rounded,
                    color: _blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    requestId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: _navy,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _statusBadge(status),
              ],
            ),
            const Divider(height: 23),
            _smallInfo(Icons.shopping_bag_outlined, productName),
            const SizedBox(height: 7),
            _smallInfo(Icons.receipt_outlined, 'Order ID: $orderId'),
            const SizedBox(height: 7),
            _smallInfo(
              Icons.person_outline_rounded,
              '$requesterName ($requesterRole)',
            ),
            const SizedBox(height: 7),
            _smallInfo(
              Icons.store_outlined,
              'Supplier: $targetSupplier',
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: .06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DISPUTE AMOUNT',
                    style: TextStyle(
                      fontSize: 9,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Rs ${amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F5),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                'Reason: $reason',
                softWrap: true,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFFB91C1C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (isPending) ...[
              const SizedBox(height: 12),
              CardActions(
                children: [
                  _primaryButton(
                      label: 'Approve & +1 Demerit',
                      icon: Icons.check_rounded,
                      color: AppTheme.success,
                      onPressed: () => _approveDispute(docId, requestId, targetSupplier),
                    ),
                  _primaryButton(
                      label: 'Reject Claim',
                      icon: Icons.close_rounded,
                      color: AppTheme.error,
                      onPressed: () => _rejectDispute(docId, requestId),
                    ),
                ],
              ),
            ] else if (isApproved) ...[
              const SizedBox(height: 9),
              const Text(
                'Return approved & demerit penalty applied to account.',
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppTheme.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _approveDispute(String docId, String requestId, String targetSupplier) async {
    try {
      await _demeritService.processDisputeApproval(
        disputeDocId: docId,
        requestId: requestId,
        targetSupplierName: targetSupplier,
      );

      await _logAdminAction(
        'RETURN_APPROVED',
        'Approved Return $requestId (+1 Demerit Point to $targetSupplier)',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Approved Return $requestId! Awarded +1 Demerit Point.'),
            backgroundColor: AppTheme.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error approving dispute: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  Future<void> _rejectDispute(String docId, String requestId) async {
    try {
      await FirebaseFirestore.instance.collection('disputes').doc(docId).set({
        'status': 'REJECTED',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _logAdminAction(
        'RETURN_REJECTED',
        'Rejected return claim $requestId',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rejected return dispute $requestId.'), backgroundColor: AppTheme.error),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rejecting dispute: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // TAB 3: DEMERITS AND BANS
  // ---------------------------------------------------------------------------

  Widget _buildDemeritsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = (snapshot.data?.docs ?? [])
            .map((doc) => AppUser.fromMap(doc.id, doc.data() as Map<String, dynamic>))
            .where((u) => u.role != 'admin')
            .toList();

        final banned = users.where((u) => u.approvalStatus == 'banned').length;
        final eligible = users.where((u) => u.demeritPoints >= 5).length;

        return ListView(
          padding: EdgeInsets.symmetric(horizontal: phoneGutter(context)).copyWith(top: 8, bottom: 40),
          children: [
            _sectionHeading(
              'Demerit Points & Business Accounts',
              'Monitor live account demerit points and manage business suspensions.',
              icon: Icons.gavel_rounded,
            ),
            _responsiveStatCards([
              _statCard(
                title: 'Total Users',
                value: '${users.length}',
                icon: Icons.store_rounded,
                color: _blue,
              ),
              _statCard(
                title: 'Ban Warning (≥5)',
                value: '$eligible',
                icon: Icons.warning_rounded,
                color: AppTheme.warning,
              ),
              _statCard(
                title: 'Banned Accounts',
                value: '$banned',
                icon: Icons.block_rounded,
                color: AppTheme.error,
              ),
            ]),
            const SizedBox(height: 14),
            const Text(
              'Registered Accounts & Demerits',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: _navy,
              ),
            ),
            const SizedBox(height: 9),
            if (users.isEmpty)
              _emptyState(
                'No user accounts found.',
                Icons.store_outlined,
              )
            else
              for (final user in users) _userDemeritCard(user),
          ],
        );
      },
    );
  }

  Widget _userDemeritCard(AppUser user) {
    final isBanned = user.approvalStatus == 'banned';
    final isWarning = user.demeritPoints >= 5;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _pageCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 43,
                  width: 43,
                  decoration: BoxDecoration(
                    color: _blue.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: _blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.businessName.isNotEmpty ? user.businessName : user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${user.role.toUpperCase()} • ${user.email}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _statusBadge(
                    isBanned
                        ? 'BANNED'
                        : isWarning
                        ? 'WARNING'
                        : 'ACTIVE',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _metricBox(
                    title: 'DEMERIT POINTS',
                    value: '${user.demeritPoints}',
                    limit: '5 = Ban Threshold',
                    color: isBanned
                        ? AppTheme.error
                        : isWarning
                            ? AppTheme.error
                            : user.demeritPoints > 0
                                ? AppTheme.warning
                                : AppTheme.success,
                    icon: isWarning ? Icons.warning_rounded : Icons.shield_rounded,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F7F7),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        InkWell(
                          onTap: () => _updateUserDemerits(user.uid, user.demeritPoints - 1),
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.remove_circle_outline, color: AppTheme.success, size: 26),
                          ),
                        ),
                        Text(
                          '${user.demeritPoints}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _navy,
                          ),
                        ),
                        InkWell(
                          onTap: () => _updateUserDemerits(user.uid, user.demeritPoints + 1),
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.add_circle, color: AppTheme.error, size: 26),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: _primaryButton(
                label: isBanned ? 'UNBAN ACCOUNT' : 'BAN ACCOUNT',
                icon: isBanned ? Icons.check_circle_rounded : Icons.block_rounded,
                color: isBanned ? AppTheme.success : AppTheme.error,
                onPressed: () => _toggleBanUser(user.uid, isBanned),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateUserDemerits(String uid, int newPoints) async {
    final clamped = newPoints < 0 ? 0 : newPoints;
    try {
      await _demeritService.setDemeritPoints(
        userId: uid,
        newPoints: clamped,
        reason: 'Manual points adjustment by Admin',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating points: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  Future<void> _toggleBanUser(String uid, bool currentlyBanned) async {
    try {
      await _demeritService.toggleUserBan(
        userId: uid,
        banUser: !currentlyBanned,
        reason: !currentlyBanned ? 'Banned by Admin from Demerits Control Panel' : 'Unbanned by Admin',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(currentlyBanned ? 'User account unbanned successfully.' : 'User account banned by Admin.'),
            backgroundColor: currentlyBanned ? AppTheme.success : AppTheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(currentlyBanned ? 'Unbanned user account.' : 'Banned user account.'),
            backgroundColor: currentlyBanned ? AppTheme.success : AppTheme.error,
          ),
        );
      }
    }
  }

  Widget _metricBox({
    required String title,
    required String value,
    required String limit,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: .2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: _navy,
              ),
            ),
          ),
          Text(
            limit,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 4: FLEET TRACKING
  // ---------------------------------------------------------------------------

  Widget _buildFleetTrackingTab() {
    return StreamBuilder<List<FleetVehicle>>(
      stream: _fleetStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _cloudError('Fleet unavailable', snapshot.error);
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final vehicles = snapshot.data ?? [];
        final totalVehicles = vehicles.length;
        final inTransit = vehicles.where((v) => v.isInTransit).length;
        final maintenance = vehicles.where((v) => v.isMaintenance).length;

        final cities = vehicles.map((v) => v.currentCity).toSet().join(' • ');

        return SingleChildScrollView(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading(
                'Live Fleet Operations Center',
                'Real-time vehicle telemetry, driver performance & penalties.',
                icon: Icons.local_shipping_rounded,
              ),
              _pageCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 170,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF14465A),
                            Color(0xFF006D69),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: 15,
                            bottom: -20,
                            child: Icon(
                              Icons.route_rounded,
                              size: 160,
                              color: Colors.white.withValues(alpha: .09),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: Colors.white,
                                  size: 29,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Fleet Command Hub',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    height: 1.15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Total Vehicles: $totalVehicles • Active Transit: $inTransit',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.blue,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).push<void>(MaterialPageRoute(
                                builder: (_) => const FleetManagementScreen(),
                              ));
                            },
                            icon: const Icon(Icons.dashboard_customize_rounded,
                                color: Colors.white),
                            label: const Text(
                              'OPEN FLEET CONTROL CENTER',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _metricBox(
                            title: 'ACTIVE FLEET',
                            value: '$totalVehicles Units',
                            limit: cities.isNotEmpty ? cities : 'No recorded cities',
                            color: _blue,
                            icon: Icons.directions_bus_rounded,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: _metricBox(
                            title: 'IN SERVICE',
                            value: '$maintenance Units',
                            limit: 'Workshop maintenance',
                            color: AppTheme.warning,
                            icon: Icons.build_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Live Fleet Vehicles',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 8),
              if (vehicles.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('No active fleet vehicles recorded.')),
                  ),
                )
              else
                ...vehicles.map((v) => _pageCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 20,
                            backgroundColor: Color(0xFFE7F4F1),
                            child: Icon(
                              Icons.local_shipping_rounded,
                              color: _blue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${v.plateNumber} (${v.vehicleModel})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                    color: _navy,
                                  ),
                                ),
                                Text(
                                  'Driver: ${v.assignedDriverName.isNotEmpty ? v.assignedDriverName : "Unassigned"}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _statusBadge(v.statusDisplay.toUpperCase()),
                        ],
                      ),
                      const Divider(height: 20),
                      _smallInfo(
                        Icons.location_on_rounded,
                        '${v.currentCity} (${v.currentLatitude.toStringAsFixed(3)}, ${v.currentLongitude.toStringAsFixed(3)})',
                      ),
                      const SizedBox(height: 6),
                      _smallInfo(
                        Icons.speed_rounded,
                        'Speed: ${v.speedKmH.toStringAsFixed(0)} km/h • Fuel: ${v.fuelLevelPercent}%',
                      ),
                      if (v.assignedDriverUid.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: _primaryButton(
                            label: 'ISSUE DRIVER PENALTY',
                            icon: Icons.gavel_rounded,
                            color: AppTheme.error,
                            onPressed: () => _confirmDriverPenaltyForVehicle(v),
                          ),
                        ),
                      ],
                    ],
                  ),
                )),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDriverPenaltyForVehicle(FleetVehicle v) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Issue Driver Penalty?'),
        content: Text(
          'Issue late delivery penalty (+1 demerit point and a PKR 2,000 deduction record) to driver ${v.assignedDriverName} for vehicle ${v.plateNumber}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Issue Penalty'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    try {
      await _fleetService.issueDriverPenalty(
        driverUid: v.assignedDriverUid,
        driverName: v.assignedDriverName,
        reason: 'Late delivery & SLA violation for ${v.plateNumber}',
        salaryDeduction: 2000,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demerit issued and deduction amount recorded.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to issue penalty: $error')),
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // TAB 5: AUDIT LOGS
  // ---------------------------------------------------------------------------

  Widget _buildAuditLogsTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _auditStream,
      builder: (context, snapshot) {
        final logs = snapshot.data?.docs.map((doc) {
          final data = doc.data();
          final createdAt = data['createdAt'];
          return <String, dynamic>{
            'action': data['action']?.toString() ?? 'LOG',
            'details': data['details']?.toString() ?? '',
            'admin': data['admin']?.toString() ??
                data['actorUid']?.toString() ?? 'Admin System',
            'timestamp': createdAt is Timestamp ? createdAt.toDate() : null,
          };
        }).where((log) => ['action', 'details', 'admin'].any(
          (field) => log[field].toString().toLowerCase().contains(_auditQuery),
        )).toList() ?? [];

        return ListView.builder(
          padding: const EdgeInsets.all(15),
          itemCount: 1 + (logs.isEmpty || snapshot.hasError ? 1 : logs.length),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeading(
                    'Administrative Audit Logs',
                    'Review platform actions and administrator activity.',
                    icon: Icons.shield_rounded,
                  ),
                  TextField(
                    onChanged: (value) => setState(
                      () => _auditQuery = value.trim().toLowerCase(),
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Search the latest 100 entries',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              );
            }
            if (snapshot.hasError) {
              return _cloudError('Audit logs unavailable', snapshot.error);
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (logs.isEmpty) {
              return _emptyState(
                _auditQuery.isEmpty
                    ? 'No audit logs recorded yet.'
                    : 'No matching audit logs.',
                Icons.receipt_long_outlined,
              );
            }
            return _auditLogCard(logs[index - 1]);
          },
        );
      },
    );
  }

  Widget _auditLogCard(Map<String, dynamic> log) {
    final action = log['action'] as String;
    final isApproval = action.contains('APPROVED');
    final isRejection = action.contains('REJECTED') ||
        action.contains('BANNED') ||
        action.contains('DELETED');

    final color = isApproval
        ? AppTheme.success
        : isRejection
        ? AppTheme.error
        : _blue;

    final icon = isApproval
        ? Icons.check_circle_outline_rounded
        : isRejection
        ? Icons.block_rounded
        : Icons.info_outline_rounded;

    final timestamp = log['timestamp'] as DateTime?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _pageCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        action,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                      Text(
                        'By: ${log['admin']}',
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    log['details'] as String,
                    softWrap: true,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: _navy,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 12,
                        color: AppTheme.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        timestamp == null ? 'Saving…' : Formatters.date(timestamp),
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class AccountAuditDialog extends StatelessWidget {
  const AccountAuditDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: EdgeInsets.all(phoneGutter(context)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: title),
                  if (actions.length.isEven)
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              content,
              const SizedBox(height: 16),
              ElevatedButtonTheme(
                data: ElevatedButtonThemeData(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                child: CardActions(
                  minimumWidth: 124,
                  children: [
                    if (actions.length.isOdd)
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ...actions,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class AdminNavigation extends StatelessWidget {
  const AdminNavigation({super.key, required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    const tabs = [
      Tab(icon: StockLinkIconTile(icon: Icons.people_alt_rounded, size: 27), child: FittedBox(fit: BoxFit.scaleDown, child: Text('Users'))),
      Tab(icon: StockLinkIconTile(icon: Icons.assignment_return_rounded, size: 27), child: FittedBox(fit: BoxFit.scaleDown, child: Text('Returns'))),
      Tab(icon: StockLinkIconTile(icon: Icons.star_rounded, accent: Icons.circle, size: 27), child: FittedBox(fit: BoxFit.scaleDown, child: Text('Demerits'))),
      Tab(icon: StockLinkIconTile(icon: Icons.directions_car_rounded, size: 27), child: FittedBox(fit: BoxFit.scaleDown, child: Text('Fleet'))),
      Tab(icon: StockLinkIconTile(icon: Icons.fact_check_rounded, size: 27), child: FittedBox(fit: BoxFit.scaleDown, child: Text('Audit Logs'))),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 13, 12, 9),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _AdminDashboardState._border),
        boxShadow: [
          BoxShadow(
            color: _AdminDashboardState._navy.withValues(alpha: .035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(10.5) / 10.5;
        final minWidth = 56.0 * (scale < 1 ? 1 : scale);
        final scroll = constraints.maxWidth < minWidth * tabs.length;
        return TabBar(
        controller: controller,
        isScrollable: scroll,
        tabAlignment: scroll ? TabAlignment.start : TabAlignment.fill,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        indicatorPadding: const EdgeInsets.symmetric(horizontal: 2),
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: _AdminDashboardState._blue,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: AppTheme.textMuted,
        labelStyle: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
        tabs: scroll
            ? [for (final tab in tabs) SizedBox(width: minWidth, child: tab)]
            : tabs,
        );
      }),
    );
  }
}
