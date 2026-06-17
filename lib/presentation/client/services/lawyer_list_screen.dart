import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../providers/lawyer_provider.dart';
import '../../shared/widgets/lawyer_card.dart';

class LawyerListScreen extends ConsumerStatefulWidget {
  final String caseType;
  const LawyerListScreen({super.key, required this.caseType});

  @override
  ConsumerState<LawyerListScreen> createState() => _LawyerListScreenState();
}

class _LawyerListScreenState extends ConsumerState<LawyerListScreen> {
  String _sort = 'rating';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.caseType.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(lawyerProvider.notifier).filterByCaseType(widget.caseType);
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lawyerProvider);
    var lawyers = List.of(state.filtered);

    // Sort
    switch (_sort) {
      case 'rating':     lawyers.sort((a, b) => b.rating.compareTo(a.rating)); break;
      case 'experience': lawyers.sort((a, b) => b.yearsOfExperience.compareTo(a.yearsOfExperience)); break;
      case 'fee_low':    lawyers.sort((a, b) => a.consultationFee.compareTo(b.consultationFee)); break;
      case 'fee_high':   lawyers.sort((a, b) => b.consultationFee.compareTo(a.consultationFee)); break;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.caseType.isEmpty ? 'All Lawyers' : widget.caseType),
      ),
      body: Column(children: [
        // Search + Sort bar
        Container(
          color: AppColors.cardBg,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => ref.read(lawyerProvider.notifier).search(v),
              decoration: InputDecoration(
                hintText: 'Search by name, city...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.slate500, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                    icon: const Icon(Icons.clear, size: 18, color: AppColors.slate500),
                    onPressed: () {
                      _searchCtrl.clear();
                      ref.read(lawyerProvider.notifier).resetFilter();
                    })
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                fillColor: AppColors.slate50,
                filled: true,
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.navyLight)),
              ),
            ),
            const SizedBox(height: 10),
            // Sort chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                Text('Sort: ', style: AppTextStyles.label),
                const SizedBox(width: 8),
                ...{
                  'rating':     'Top Rated',
                  'experience': 'Most Experienced',
                  'fee_low':    'Lowest Fee',
                  'fee_high':   'Highest Fee',
                }.entries.map((e) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _sort = e.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _sort == e.key ? AppColors.navyButton : AppColors.slate50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _sort == e.key ? AppColors.navyButton : AppColors.slate200),
                      ),
                      child: Text(e.value, style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'Poppins',
                          color: _sort == e.key ? AppColors.white : AppColors.slate500)),
                    ),
                  ),
                )),
              ]),
            ),
          ]),
        ),

        // Results
        Expanded(
          child: lawyers.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.search_off_rounded, size: 48, color: AppColors.slate200),
            const SizedBox(height: 12),
            Text('No lawyers found', style: AppTextStyles.heading4.copyWith(color: AppColors.slate500)),
            const SizedBox(height: 4),
            Text('Try a different search or filter', style: AppTextStyles.bodySmall),
          ]))
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: lawyers.length,
            itemBuilder: (_, i) => LawyerCard(lawyer: lawyers[i]),
          ),
        ),
      ]),
    );
  }
}
