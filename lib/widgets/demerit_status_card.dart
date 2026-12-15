import 'package:material_ui/material_ui.dart';
import '../models/app_user.dart';
import '../services/demerit_service.dart';
import '../theme/app_theme.dart';

/// Demerit Points Status & Account Ban Warning Card
/// Displays live user demerit points, risk classification, and suspension warning banners
/// across Shopkeeper, Wholesaler, Company, and Transporter dashboards and profiles.
class DemeritStatusCard extends StatelessWidget {
  final AppUser user;
  final bool compact;

  const DemeritStatusCard({
    super.key,
    required this.user,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final points = user.demeritPoints;
    final isBanned = user.isBanned;
    final isCritical = points >= 5 || isBanned;
    final isWarning = points >= 1 && points < 5;

    final cardBg = isCritical
        ? const Color(0xFFFEF2F2)
        : isWarning
            ? const Color(0xFFFFFBEB)
            : const Color(0xFFF2F7F7);

    final borderColor = isCritical
        ? const Color(0xFFFCA5A5)
        : isWarning
            ? const Color(0xFFFDE68A)
            : const Color(0xFFE2E8F0);

    final iconColor = isCritical
        ? AppTheme.error
        : isWarning
            ? AppTheme.warning
            : AppTheme.success;

    final badgeColor = isCritical
        ? AppTheme.error
        : isWarning
            ? AppTheme.warning
            : AppTheme.success;

    final badgeBg = isCritical
        ? const Color(0xFFFEE2E2)
        : isWarning
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFDCFCE7);

    final statusText = isBanned
        ? 'ACCOUNT SUSPENDED'
        : isCritical
            ? 'CRITICAL WARNING'
            : isWarning
                ? (points >= 3 ? 'MODERATE RISK' : 'LOW RISK')
                : 'GOOD STANDING';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: iconColor.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: compact ? 36 : 42,
                width: compact ? 36 : 42,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCritical
                      ? Icons.warning_rounded
                      : isWarning
                          ? Icons.warning_amber_rounded
                          : Icons.shield_rounded,
                  color: iconColor,
                  size: compact ? 20 : 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$points / 5 Demerit Points',
                          style: TextStyle(
                            fontSize: compact ? 13.5 : 15,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.navy,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: badgeColor,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: (points / 5).clamp(0.0,1.0).toDouble(),
                      color: iconColor, minHeight: 6, borderRadius: BorderRadius.circular(6)),
                    const SizedBox(height: 6),
                    const Text(
                      '5 points trigger a warning. Admins review suspensions.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Ban Warning Alert Banner Box
          if (isCritical) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.gavel_rounded,
                      color: AppTheme.error, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isBanned
                          ? 'Your account is suspended due to policy violations. Contact StockLink Admin.'
                          : 'Your account has reached the warning threshold. You can appeal below.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.error,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isWarning && !compact) ...[
            const SizedBox(height: 10),
            const Text(
              'Review your point history before submitting an appeal.',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFFB45309),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          // Appeal Demerit Points Button
          if (points > 0 && user.role != 'admin') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.navy,
                  side: BorderSide(color: iconColor.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11)),
                ),
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text(
                  'Appeal Demerit Points to Admin',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
                onPressed: () => _showAppealDialog(context, user),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showAppealDialog(BuildContext context, AppUser user) {
    final controller = TextEditingController();
    bool submitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Demerit penalty appeal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'You currently have ${user.demeritPoints} demerit point(s). Explain why these points should be removed by Administration:',
                style: const TextStyle(fontSize: 12.5, color: AppTheme.navy),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 4,
                maxLength: 1000,
                decoration: InputDecoration(
                  hintText: 'Provide detailed justification, order IDs, or dispute context...',
                  hintStyle: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                  filled: true,
                  fillColor: const Color(0xFFF2F7F7),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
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
                backgroundColor: AppTheme.blue,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: submitting
                  ? null
                  : () async {
                      final reason = controller.text.trim();
                      if (reason.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a reason for your appeal.')),
                        );
                        return;
                      }

                      setDialogState(() => submitting = true);

                      try {
                        final demeritService = DemeritService();
                        await demeritService.submitDemeritAppeal(
                          user: user,
                          reason: reason,
                        );

                        if (ctx.mounted) Navigator.pop(ctx);

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Demerit appeal submitted to Admin successfully!'),
                              backgroundColor: AppTheme.success,
                            ),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Appeal error: $e'), backgroundColor: AppTheme.error),
                          );
                        }
                      } finally {
                        if (ctx.mounted) setDialogState(() => submitting = false);
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Submit Appeal'),
            ),
          ],
        ),
      ),
    );
  }
}
