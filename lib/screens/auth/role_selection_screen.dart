import 'package:material_ui/material_ui.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stocklink_icon_tile.dart';

class RoleSelectionScreen extends StatefulWidget {
  final Function(String role)? onRoleSelected;
  final VoidCallback? onBack;

  const RoleSelectionScreen({
    super.key,
    this.onRoleSelected,
    this.onBack,
  });

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String _selectedRole = 'shopkeeper';

  final List<Map<String, dynamic>> _roles = [
    {
      'id': 'company',
      'title': 'Company',
      'subtitle': '(Manufacturer)',
      'icon': Icons.factory_rounded,
    },
    {
      'id': 'wholesaler',
      'title': 'Wholesaler',
      'subtitle': 'Buy in bulk & resell',
      'icon': Icons.warehouse_rounded,
    },
    {
      'id': 'shopkeeper',
      'title': 'Shopkeeper',
      'subtitle': '(Retailer)',
      'icon': Icons.storefront_rounded,
    },
    {
      'id': 'transporter',
      'title': 'Transporter',
      'subtitle': 'Deliver orders & cargo',
      'icon': Icons.local_shipping_rounded,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back Button
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_rounded,
                      color: AppTheme.navy, size: 20),
                  onPressed: widget.onBack ?? () => Navigator.pop(context),
                ),
              ),
              const SizedBox(height: 10),

              const Center(child: StockLinkIconTile(size: 56, iconSize: 42)),
              const SizedBox(height: 16),

              // Titles
              const Text(
                'Choose your role',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.navy,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Select how you use StockLink.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 24),

              // Role Cards List
              ..._roles.map((roleInfo) {
                final id = roleInfo['id'] as String;
                final isSelected = _selectedRole == id;

                return Semantics(
                    selected: isSelected,
                    button: true,
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedRole = id),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.surfaceElevated
                              : AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? AppTheme.blue : AppTheme.border,
                            width: isSelected ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected
                                  ? AppTheme.blue.withValues(alpha: 0.15)
                                  : Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            StockLinkIconTile(
                              icon: roleInfo['icon'] as IconData,
                              size: 38,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    roleInfo['title'] as String,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    roleInfo['subtitle'] as String,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? AppTheme.blue
                                    : Colors.transparent,
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.blue
                                      : AppTheme.border,
                                  width: 2,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check_rounded,
                                      size: 16, color: Colors.white)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ));
              }),
              const SizedBox(height: 20),

              // Continue Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.blue,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                  shadowColor: AppTheme.blue.withValues(alpha: 0.4),
                ),
                onPressed: () {
                  if (widget.onRoleSelected != null) {
                    widget.onRoleSelected!(_selectedRole);
                  } else {
                    Navigator.pop(context, _selectedRole);
                  }
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Continue',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.white),
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18, color: Colors.white),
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
