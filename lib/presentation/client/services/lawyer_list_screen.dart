import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/lawyer_model.dart';
import '../../../providers/lawyer_provider.dart';

/// Simple lawyer listing for a selected case type.
/// No search bar, no sort chips, no "featured" styling — just every
/// matching lawyer with photo, name, years of experience and case type.
/// Tapping a lawyer opens their full profile (/client/lawyer/:id).
class LawyerListScreen extends ConsumerStatefulWidget {
  final String caseType;
  const LawyerListScreen({super.key, required this.caseType});

  @override
  ConsumerState<LawyerListScreen> createState() => _LawyerListScreenState();
}

class _LawyerListScreenState extends ConsumerState<LawyerListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final notifier = ref.read(lawyerProvider.notifier);
    // Always refetch on screen entry so newly registered/approved lawyers
    // show up immediately instead of only after a full app restart.
    // No filterByCaseType call here — the build method filters inline
    // so there is never a stale-state first frame.
    await notifier.loadApprovedLawyers();
  }

  /// Filter state.all synchronously inside build so the very first frame
  /// already shows the correct, scoped list — no post-frame flash.
  List<LawyerModel> _filter(List<LawyerModel> all) {
    if (widget.caseType.isEmpty) return all;
    final q = widget.caseType.toLowerCase().trim();
    return all.where((l) => _matchesCaseType(l.caseTypes, q)).toList();
  }

  /// Handles both new full labels ("Criminal Law") and old short tags
  /// ("Criminal") that lawyers registered with before labels were aligned.
  static bool _matchesCaseType(List<String> caseTypes, String query) {
    const aliases = <String, List<String>>{
      'criminal':      ['criminal law'],
      'civil':         ['civil litigation'],
      'family':        ['family law', 'divorce cases'],
      'corporate':     ['corporate law'],
      'tax':           ['tax law'],
      'labour':        ['labour law', 'employment law'],
      'property':      ['property disputes', 'real estate law'],
      'ip':            ['intellectual property'],
      'constitutional':['constitutional law'],
    };
    for (final raw in caseTypes) {
      final tag = raw.toLowerCase().trim();
      if (query.contains(tag) || tag.contains(query)) return true;
      final mapped = aliases[tag];
      if (mapped != null && mapped.any((m) => m == query || query.contains(m) || m.contains(query))) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lawyerProvider);
    final lawyers = _filter(state.all);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.caseType.isEmpty ? 'All Lawyers' : widget.caseType),
      ),
      body: Builder(builder: (_) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.error != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.danger),
                const SizedBox(height: 12),
                Text('Could not load lawyers', style: AppTextStyles.heading4),
                const SizedBox(height: 4),
                Text(state.error!, textAlign: TextAlign.center, style: AppTextStyles.bodySmall),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _load, child: const Text('Retry')),
              ]),
            ),
          );
        }

        if (lawyers.isEmpty) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.search_off_rounded, size: 48, color: AppColors.slate200),
              const SizedBox(height: 12),
              Text('No lawyers found', style: AppTextStyles.heading4.copyWith(color: AppColors.slate500)),
              const SizedBox(height: 4),
              Text(
                widget.caseType.isEmpty
                    ? 'No approved lawyers yet'
                    : 'No lawyers listed under "${widget.caseType}" yet',
                style: AppTextStyles.bodySmall,
              ),
            ]),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: lawyers.length,
          itemBuilder: (_, i) => _SimpleLawyerTile(lawyer: lawyers[i]),
        );
      }),
    );
  }
}

class _SimpleLawyerTile extends StatelessWidget {
  final LawyerModel lawyer;
  const _SimpleLawyerTile({required this.lawyer});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/client/lawyer/${lawyer.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.navyChip,
            backgroundImage: (lawyer.photoUrl != null && lawyer.photoUrl!.isNotEmpty) ? NetworkImage(lawyer.photoUrl!) : null,
            child: lawyer.photoUrl == null
                ? Text(Helpers.initials(lawyer.name),
                style: const TextStyle(
                    color: AppColors.navyLight,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins'))
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lawyer.name, style: AppTextStyles.heading4, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(
                lawyer.caseTypes.isNotEmpty ? lawyer.caseTypes.take(2).join(', ') : '-',
                style: AppTextStyles.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(Helpers.experienceText(lawyer.yearsOfExperience),
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.slate300),
        ]),
      ),
    );
  }
}