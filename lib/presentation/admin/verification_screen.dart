import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/helpers.dart';
import '../../data/models/lawyer_model.dart';
import '../../data/repositories/lawyer_repository.dart';
import '../../providers/lawyer_provider.dart';
import '../shared/widgets/primary_button.dart';

// Provider that fetches pending lawyers directly from API
final pendingLawyersProvider =
FutureProvider<List<LawyerModel>>((ref) async {
  final repo = ref.watch(lawyerRepositoryProvider);
  return repo.getPendingLawyers();
});

class VerificationScreen extends ConsumerWidget {
  const VerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingLawyersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Lawyer Verification'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.refresh(pendingLawyersProvider),
          ),
        ],
      ),
      body: pending.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.error_outline_rounded,
                size: 48, color: AppColors.danger),
            const SizedBox(height: 12),
            Text('Failed to load: $e',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.slate500)),
            const SizedBox(height: 16),
            TextButton(
                onPressed: () => ref.refresh(pendingLawyersProvider),
                child: const Text('Retry')),
          ]),
        ),
        data: (lawyers) => lawyers.isEmpty
            ? Center(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 64, color: AppColors.success),
                  const SizedBox(height: 16),
                  Text('All caught up!', style: AppTextStyles.heading3),
                  const SizedBox(height: 8),
                  Text('No pending verifications.',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.slate500)),
                ]))
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: lawyers.length,
          itemBuilder: (_, i) =>
              _PendingCard(lawyer: lawyers[i]),
        ),
      ),
    );
  }
}

class _PendingCard extends ConsumerStatefulWidget {
  final LawyerModel lawyer;
  const _PendingCard({required this.lawyer});
  @override
  ConsumerState<_PendingCard> createState() => _PendingCardState();
}

class _PendingCardState extends ConsumerState<_PendingCard> {
  bool _expanded = false;
  bool _loading  = false;
  final _rejectReasonCtrl = TextEditingController();
  final _repo = LawyerRepository();

  @override
  void dispose() {
    _rejectReasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    setState(() => _loading = true);
    try {
      await _repo.approveLawyer(widget.lawyer.id);
      ref.refresh(pendingLawyersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Lawyer approved ✓'),
            backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: AppColors.danger));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reject() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rejection Reason'),
        content: TextField(
          controller: _rejectReasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
              hintText: 'e.g. Invalid Bar Council certificate'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () =>
                Navigator.pop(context, _rejectReasonCtrl.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;
    setState(() => _loading = true);
    try {
      await _repo.rejectLawyer(
          firebaseUid: widget.lawyer.id, reason: reason);
      ref.refresh(pendingLawyersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Lawyer rejected'),
            backgroundColor: AppColors.warning));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: AppColors.danger));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lawyer;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.warningLight, width: 1.5)),
      child: Column(children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.navyChip,
            child: Text(Helpers.initials(l.name),
                style: const TextStyle(
                    color: AppColors.navyLight,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins')),
          ),
          title: Text(l.name, style: AppTextStyles.heading4),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.email, style: AppTextStyles.bodySmall),
            const SizedBox(height: 2),
            Text('Submitted: ${Helpers.timeAgo(l.createdAt)}',
                style: AppTextStyles.caption),
          ]),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(20)),
              child: Text('PENDING',
                  style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning, fontWeight: FontWeight.w700)),
            ),
            IconButton(
              icon: Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.slate500),
              onPressed: () => setState(() => _expanded = !_expanded),
            ),
          ]),
        ),

        if (_expanded) ...[
          const Divider(height: 0),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _row('Phone', l.phone),
              _row('Location', '${l.city}, ${l.state}'),
              if (l.barCouncilNo != null) _row('Bar Council No', l.barCouncilNo!),
              if (l.yearsOfExperience > 0) _row('Experience', '${l.yearsOfExperience} yrs'),
              if (l.courts.isNotEmpty) _row('Courts', l.courts.join(', ')),
              if (l.caseTypes.isNotEmpty) _row('Practice', l.caseTypes.join(', ')),
              const SizedBox(height: 14),

              Text('Documents', style: AppTextStyles.heading4),
              const SizedBox(height: 10),
              if (l.barCertUrl != null) _docTile('Bar Council Certificate', l.barCertUrl!),
              if (l.govtIdUrl  != null) _docTile('Aadhaar / Govt ID', l.govtIdUrl!),
              if (l.advocateIdUrl != null) _docTile('Advocate ID Card', l.advocateIdUrl!),

              const SizedBox(height: 16),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else
                Row(children: [
                  Expanded(child: PrimaryButton(
                    label: '✓ Approve',
                    bgColor: AppColors.success,
                    onPressed: _approve,
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: PrimaryButton(
                    label: '✗ Reject',
                    bgColor: AppColors.danger,
                    onPressed: _reject,
                  )),
                ]),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 120,
          child: Text(k, style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500))),
      Expanded(child: Text(v,
          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600))),
    ]),
  );

  Widget _docTile(String label, String url) => GestureDetector(
    onTap: () {/* TODO: open url in browser or in-app viewer */},
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
          color: AppColors.slate50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.divider)),
      child: Row(children: [
        const Icon(Icons.description_rounded, color: AppColors.navyLight, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: AppColors.infoLight, borderRadius: BorderRadius.circular(6)),
          child: Text('View',
              style: AppTextStyles.caption
                  .copyWith(color: AppColors.info, fontWeight: FontWeight.w700)),
        ),
      ]),
    ),
  );
}
