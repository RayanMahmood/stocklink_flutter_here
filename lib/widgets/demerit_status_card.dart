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

    final iconColor = isCritical
        ? AppTheme.error
        : isWarning
            ? AppTheme.warning
            : AppTheme.success;

    final statusText = isBanned
        ? 'ACCOUNT SUSPENDED'
        : isCritical
            ? 'CRITICAL WARNING'
            : isWarning
                ? (points >= 3 ? 'MODERATE RISK' : 'LOW RISK')
                : 'GOOD STANDING';

    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: AppTheme.cardDecoration(
        borderColor: isCritical
            ? AppTheme.error.withValues(alpha: .45)
            : AppTheme.border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
                isCritical
                    ? Icons.warning_amber_rounded
                    : Icons.shield_outlined,
                color: iconColor,
                size: 22),
            const SizedBox(width: 8),
            Expanded(
                child: Text(statusText,
                    style: TextStyle(
                        color: iconColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 10),
          Text('$points / 5 Demerit Points',
              style: compact
                  ? Theme.of(context).textTheme.titleMedium
                  : Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Semantics(
            label: '$points demerit points. Warning at 5.',
            child: Row(
              spacing: 5,
              children: List.generate(
                  5,
                  (index) => Expanded(
                        child: Container(
                          height: 7,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: index < points ? iconColor : AppTheme.border,
                          ),
                        ),
                      )),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '5 points trigger a warning. Admins review suspensions.',
            style:
                TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.4),
          ),

          // Ban Warning Alert Banner Box
          if (isCritical) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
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
                        fontSize: 13,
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
                fontSize: 13,
                color: AppTheme.warning,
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                  hintText:
                      'Provide detailed justification, order IDs, or dispute context...',
                  hintStyle: const TextStyle(
                      fontSize: 11.5, color: AppTheme.textMuted),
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
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: submitting
                  ? null
                  : () async {
                      final reason = controller.text.trim();
                      if (reason.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Please enter a reason for your appeal.')),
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
                              content: Text(
                                  'Demerit appeal submitted to Admin successfully!'),
                              backgroundColor: AppTheme.success,
                            ),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('Appeal error: $e'),
                                backgroundColor: AppTheme.error),
                          );
                        }
                      } finally {
                        if (ctx.mounted) {
                          setDialogState(() => submitting = false);
                        }
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Submit Appeal'),
            ),
          ],
        ),
      ),
    );
  }
}
