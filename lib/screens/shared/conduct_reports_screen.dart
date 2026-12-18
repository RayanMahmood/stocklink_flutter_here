import '../../widgets/status_badge.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/conduct_report.dart';
import '../../models/demerit_log.dart';
import '../../models/demerit_appeal.dart';
import '../../providers/session_provider.dart';
import '../../services/conduct_report_service.dart';
import '../../services/demerit_service.dart';
import '../../widgets/demerit_status_card.dart';
import '../../theme/app_theme.dart';

void openDemeritAccount(BuildContext context, {bool showSubmitted = false}) {
  if (!context.mounted) return;
  final uid = context.read<SessionProvider>().profile?.uid;
  if (uid == null) return;
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          DemeritAccountScreen(uid: uid, showSubmitted: showSubmitted),
    ),
  );
}

Future<void> showConductReportDialog(
  BuildContext context, {
  required String orderId,
  required ConductReportKind kind,
}) async {
  final service = ConductReportService();
  var reason = '';
  var saving = false;
  String? error;
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, update) => AlertDialog(
        scrollable: true,
        title: Text(kind.label),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Order $orderId'),
            const SizedBox(height: 8),
            const Text(
                'Describe what happened and include any relevant evidence references.'),
            const SizedBox(height: 8),
            TextField(
              minLines: 3,
              maxLines: 5,
              maxLength: 1000,
              enabled: !saving,
              onChanged: (value) => reason = value,
              decoration: InputDecoration(
                  labelText: 'What happened?', errorText: error),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (reason.trim().length < 10) {
                      update(() => error = 'Enter at least 10 characters.');
                      return;
                    }
                    update(() {
                      saving = true;
                      error = null;
                    });
                    try {
                      await service.submit(
                          orderId: orderId, kind: kind, reason: reason);
                      if (dialog.mounted) Navigator.pop(dialog, true);
                    } catch (failure) {
                      if (dialog.mounted) {
                        update(() {
                          saving = false;
                          error = 'Could not submit: $failure';
                        });
                      }
                    }
                  },
            child: Text(saving ? 'Submitting…' : 'Submit for review'),
          ),
        ],
      ),
    ),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Report submitted for admin review.'),
        action: SnackBarAction(
          label: 'View reports',
          onPressed: () => openDemeritAccount(context, showSubmitted: true),
        ),
      ),
    );
  }
}

class DemeritAccountScreen extends StatefulWidget {
  const DemeritAccountScreen({
    super.key,
    required this.uid,
    this.showSubmitted = false,
  });

  final String uid;
  final bool showSubmitted;

  @override
  State<DemeritAccountScreen> createState() => _DemeritAccountScreenState();
}

class _DemeritAccountScreenState extends State<DemeritAccountScreen> {
  final _reports = ConductReportService();
  late final _received = _reports.watchReceived(widget.uid);
  late final _filed = _reports.watchFiled(widget.uid);
  late final _points = DemeritService().watchDemeritLogsForUser(widget.uid);
  late final _appeals = DemeritService().watchUserDemeritAppeals(widget.uid);

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionProvider>().profile;
    if (profile?.uid != widget.uid) {
      return const Scaffold(
          body: Center(child: Text('Sign in to view your account.')));
    }

    return DefaultTabController(
      length: 4,
      initialIndex: widget.showSubmitted ? 2 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const StockLinkScreenTitle('Demerits and reports',
              icon: Icons.shield_outlined),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Points'),
              Tab(text: 'Received'),
              Tab(text: 'Submitted'),
              Tab(text: 'Appeals'),
            ],
          ),
        ),
        body: SafeArea(
            top: false,
            child: TabBarView(
              children: [
                _recordList<DemeritLog>(
                  _points,
                  empty: 'No point changes recorded.',
                  header: DemeritStatusCard(user: profile!),
                  entry: (log) => Card(
                      child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _statusBadge(
                                  '${log.pointsDelta > 0 ? '+' : ''}${log.pointsDelta} points',
                                  color: log.pointsDelta > 0
                                      ? AppTheme.error
                                      : AppTheme.blue),
                              Text('Balance ${log.newPoints}'),
                            ]),
                        const SizedBox(height: 8),
                        Text(log.reason,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        if (log.orderId.isNotEmpty)
                          Text('Order ${log.orderId}'),
                        Text(Formatters.date(log.createdAt),
                            style: const TextStyle(color: AppTheme.textMuted)),
                      ],
                    ),
                  )),
                ),
                _recordList<ConductReport>(
                  _received,
                  empty: 'No reports received.',
                  entry: (report) => _reportCard(context, report),
                ),
                _recordList<ConductReport>(
                  _filed,
                  empty: 'No reports submitted.',
                  entry: (report) => _reportCard(context, report),
                ),
                _recordList<DemeritAppeal>(
                  _appeals,
                  empty: 'No appeals submitted.',
                  entry: (appeal) => _appealCard(context, appeal),
                ),
              ],
            )),
      ),
    );
  }
}

class ConductReviewScreen extends StatefulWidget {
  const ConductReviewScreen({super.key});

  @override
  State<ConductReviewScreen> createState() => _ConductReviewScreenState();
}

class _ConductReviewScreenState extends State<ConductReviewScreen> {
  final _service = ConductReportService();
  late final _reports = _service.watchForAdmin();
  final _demerits = DemeritService();
  late final _appeals = _demerits.watchAllDemeritAppeals();

  Future<void> _review(ConductReport report) async {
    var points = 1;
    var note = '';
    var saving = false;
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) => AlertDialog(
          scrollable: true,
          title: const Text('Review report'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Order ${report.orderId}'),
              Text(report.reason),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: points,
                decoration: const InputDecoration(labelText: 'Decision'),
                items: [
                  const DropdownMenuItem(
                      value: 0, child: Text('Dismiss without points')),
                  for (var value = 1;
                      value <= DemeritService.banThreshold;
                      value++)
                    DropdownMenuItem(
                        value: value,
                        child: Text('Issue $value demerit point(s)')),
                ],
                onChanged:
                    saving ? null : (value) => update(() => points = value!),
              ),
              const SizedBox(height: 12),
              TextField(
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                enabled: !saving,
                onChanged: (value) => note = value,
                decoration: InputDecoration(
                    labelText: 'Decision reason', errorText: error),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      update(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await _service.review(report,
                            points: points, note: note);
                        if (dialog.mounted) Navigator.pop(dialog, true);
                      } catch (failure) {
                        if (dialog.mounted) {
                          update(() {
                            saving = false;
                            error = 'Could not save: $failure';
                          });
                        }
                      }
                    },
              child: Text(saving ? 'Saving…' : 'Record decision'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Decision recorded.')),
      );
    }
  }

  Future<void> _reviewAppeal(DemeritAppeal appeal) async {
    var note = '';
    var saving = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) {
          Future<void> decide(bool approve) async {
            update(() {
              saving = true;
              error = null;
            });
            try {
              await _demerits.processAppealReview(
                appealId: appeal.id,
                userId: appeal.userId,
                approve: approve,
                adminNotes: note,
              );
              if (dialog.mounted) Navigator.pop(dialog);
            } catch (failure) {
              if (dialog.mounted) {
                update(() {
                  saving = false;
                  error = 'Could not save: $failure';
                });
              }
            }
          }

          return AlertDialog(
            scrollable: true,
            title: const Text('Review demerit appeal'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appeal.reason),
                const SizedBox(height: 12),
                TextField(
                  enabled: !saving,
                  maxLength: 1000,
                  maxLines: 3,
                  onChanged: (value) => note = value,
                  decoration: InputDecoration(
                    labelText: 'Decision reason',
                    errorText: error,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialog),
                child: const Text('Cancel'),
              ),
              OutlinedButton(
                onPressed: saving ? null : () => decide(false),
                child: const Text('Decline'),
              ),
              FilledButton(
                onPressed: saving ? null : () => decide(true),
                child: Text(saving ? 'Saving…' : 'Approve and remove 1 point'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const StockLinkScreenTitle('Investigation queue',
                icon: Icons.fact_check_rounded),
            bottom: const TabBar(
                tabs: [Tab(text: 'Reports'), Tab(text: 'Appeals')]),
          ),
          body: TabBarView(
            children: [
              _recordList<ConductReport>(
                _reports,
                empty: 'No reports awaiting review or previously decided.',
                entry: (report) => _reportCard(
                  context,
                  report,
                  admin: true,
                  onReview: report.isPending ? () => _review(report) : null,
                ),
              ),
              _recordList<DemeritAppeal>(
                _appeals,
                empty: 'No appeals submitted.',
                entry: (appeal) => _appealCard(
                  context,
                  appeal,
                  showAccount: true,
                  onReview: appeal.status == 'PENDING'
                      ? () => _reviewAppeal(appeal)
                      : null,
                ),
              ),
            ],
          ),
        ),
      );
}

Widget _appealCard(
  BuildContext context,
  DemeritAppeal appeal, {
  bool showAccount = false,
  VoidCallback? onReview,
}) =>
    Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statusBadge(appeal.status),
            const SizedBox(height: 8),
            if (showAccount) Text('${appeal.userName} • ${appeal.userId}'),
            Text(Formatters.date(appeal.createdAt)),
            const SizedBox(height: 8),
            Text(appeal.reason),
            if (appeal.adminNotes.isNotEmpty)
              Text('Decision: ${appeal.adminNotes}'),
            if (onReview != null)
              FilledButton(
                  onPressed: onReview, child: const Text('Review appeal')),
          ],
        ),
      ),
    );

Widget _recordList<T>(
  Stream<List<T>> stream, {
  required String empty,
  required Widget Function(T) entry,
  Widget? header,
}) =>
    StreamBuilder<List<T>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
              child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Unable to load records: ${snapshot.error}'),
          ));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final records = snapshot.data!;
        final headerCount = header == null ? 0 : 1;
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: headerCount + (records.isEmpty ? 1 : records.length),
          itemBuilder: (context, index) {
            if (header != null && index == 0) {
              return Padding(
                  padding: const EdgeInsets.only(bottom: 12), child: header);
            }
            if (records.isEmpty) {
              return Card(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(children: [
                        const StockLinkIconTile(
                            icon: Icons.inbox_outlined, size: 52),
                        const SizedBox(height: 10),
                        Text(empty, textAlign: TextAlign.center),
                      ])));
            }
            return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: entry(records[index - headerCount]));
          },
        );
      },
    );

Widget _reportCard(
  BuildContext context,
  ConductReport report, {
  bool admin = false,
  VoidCallback? onReview,
}) =>
    Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                overflowSpacing: 6,
                children: [
                  Text(report.kind.label,
                      style: Theme.of(context).textTheme.titleMedium),
                  _statusBadge(report.statusLabel),
                ]),
            const Divider(height: 22),
            Text('Order ${report.orderId}'),
            if (report.createdAt != null)
              Text(Formatters.date(report.createdAt!)),
            if (admin) ...[
              Text('Reported by ${report.reporterUid}'),
              Text('Reported account ${report.targetUid}'),
            ],
            const SizedBox(height: 8),
            Text(report.reason),
            if (report.reviewNote.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Review decision',
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(report.reviewNote),
                    ]),
              ),
            ],
            if (onReview != null) ...[
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: onReview, child: const Text('Review report')),
            ],
          ],
        ),
      ),
    );

Widget _statusBadge(String label, {Color? color}) {
  final value = label.toLowerCase();
  final tone = color ??
      (value.contains('reject')
          ? AppTheme.error
          : value.contains('pending')
              ? const Color(0xff885100)
              : AppTheme.blue);
  return StatusBadge(label.replaceAll('_', ' '), color: tone);
}
