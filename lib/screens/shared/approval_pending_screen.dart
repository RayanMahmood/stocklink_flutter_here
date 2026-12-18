import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';

import '../../theme/app_theme.dart';
import '../../providers/session_provider.dart';

class ApprovalPendingScreen extends StatelessWidget {
  final VoidCallback? onBackToLogin;

  const ApprovalPendingScreen({
    super.key,
    this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final profile = session.profile;
    final isRejected = profile?.approvalStatus == 'rejected';
    final rejectionReason = profile?.rejectionReason ?? '';

    return Scaffold(
      appBar: AppBar(
        title: StockLinkScreenTitle(
          isRejected ? 'Registration rejected' : 'Approval pending',
          icon:
              isRejected ? Icons.gpp_bad_rounded : Icons.verified_user_rounded,
        ),
        leading: onBackToLogin != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: onBackToLogin,
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration(borderRadius: 24),
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: isRejected
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isRejected
                            ? Icons.assignment_late_outlined
                            : Icons.pending_actions_rounded,
                        size: 34,
                        color: isRejected ? AppTheme.error : AppTheme.warning,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      isRejected
                          ? 'Application declined'
                          : 'Application under review',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isRejected
                          ? 'The review team declined your registration. Check the feedback below or contact support for help.'
                          : 'Our team is reviewing your business details and documents. You can access the marketplace once your account is approved.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textMuted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Rejection Reason Callout
                    if (isRejected && rejectionReason.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Rejection Reason from Administrator:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              rejectionReason,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF991B1B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isRejected
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isRejected
                              ? const Color(0xFFFCA5A5)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Text(
                        isRejected
                            ? 'APPROVAL STATUS: REJECTED'
                            : 'APPROVAL STATUS: PENDING',
                        style: TextStyle(
                          color: isRejected
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFD97706),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Support line: support@stocklink.com')),
                            );
                          },
                          icon:
                              const Icon(Icons.support_agent_rounded, size: 18),
                          label: const Text('Contact Support'),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.error,
                          ),
                          onPressed: () async {
                            await context.read<SessionProvider>().signOut();
                          },
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('Sign Out'),
                        ),
                      ],
                    ),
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
