import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/route_names.dart';
import '../../../core/utils/helpers.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/lawyer_provider.dart';
import '../../shared/widgets/lawyer_card.dart';

const List<Map<String, dynamic>> _categories = [
  {'name': 'Criminal Cases',              'icon': Icons.gavel_rounded,            'color': 0xFFD84040},
  {'name': 'Civil Cases',                 'icon': Icons.account_balance_rounded,  'color': 0xFF0EA5E9},
  {'name': 'Family & Personal Cases',     'icon': Icons.family_restroom_rounded,  'color': 0xFF1876D1},
  {'name': 'Corporate & Business Cases',  'icon': Icons.business_rounded,         'color': 0xFF8B5CF6},
  {'name': 'Consumer Cases',              'icon': Icons.shopping_bag_rounded,     'color': 0xFF0D9488},
  {'name': 'Property & Real Estate Cases','icon': Icons.home_work_rounded,        'color': 0xFF1A9E6B},
  {'name': 'Tax & Financial Cases',       'icon': Icons.calculate_rounded,        'color': 0xFFB45309},
  {'name': 'Immigration & Visa Cases',    'icon': Icons.flight_rounded,           'color': 0xFF0EA5E9},
];

class ClientHomeScreen extends ConsumerWidget {
  const ClientHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final lawyerState = ref.watch(lawyerProvider);
    final allLawyers = lawyerState.all;
    final topLawyers = allLawyers.take(5).toList();
    final topRated   = allLawyers.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            expandedHeight: 160,
            floating: false,
            pinned: true,
            backgroundColor: AppColors.navyPrimary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: AppColors.navyPrimary,
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${Helpers.greeting()},', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.navyChip)),
                      Text(user?.name.split(' ').first ?? 'User',
                          style: AppTextStyles.heading2.copyWith(color: AppColors.white)),
                    ])),
                    Stack(children: [
                      const CircleAvatar(
                        radius: 22, backgroundColor: AppColors.navyButton,
                        child: Icon(Icons.person_rounded, color: AppColors.navyChip, size: 24),
                      ),
                      Positioned(top: 0, right: 0,
                          child: Container(
                            width: 10, height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.gold, shape: BoxShape.circle,
                              border: Border.fromBorderSide(BorderSide(color: AppColors.navyPrimary, width: 1.5)),
                            ),
                          )),
                    ]),
                  ]),
                ]),
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: TextField(
                  onTap: () => context.push(RouteNames.lawyerList),
                  readOnly: true,
                  decoration: InputDecoration(
                    hintText: 'Search lawyers, specializations...',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.slate500),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    fillColor: Colors.transparent,
                    filled: true,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                // Categories
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Top Services', style: AppTextStyles.heading3),
                  TextButton(onPressed: () => context.push(RouteNames.clientServices),
                      child: Text('See All', style: AppTextStyles.goldAccent)),
                ]),
                const SizedBox(height: 12),
                SizedBox(
                  height: 88,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final cat = _categories[i];
                      return GestureDetector(
                        onTap: () => context.push('${RouteNames.lawyerList}?type=${cat['name']}'),
                        child: Column(children: [
                          Container(
                            width: 56, height: 56,
                            decoration: BoxDecoration(
                              color: Color(cat['color'] as int).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(cat['icon'] as IconData,
                                color: Color(cat['color'] as int), size: 26),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(width: 64, child: Text(cat['name'] as String,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption.copyWith(color: AppColors.slate900),
                              maxLines: 2)),
                        ]),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // Featured Lawyers
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Featured Lawyers', style: AppTextStyles.heading3),
                  TextButton(onPressed: () => context.push(RouteNames.lawyerList),
                      child: Text('See All', style: AppTextStyles.goldAccent)),
                ]),
                const SizedBox(height: 12),
                topLawyers.isEmpty
                    ? const SizedBox(
                  height: 210,
                  child: Center(child: Text('No lawyers available')),
                )
                    : SizedBox(
                  height: 210,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: topLawyers.length,
                    itemBuilder: (_, i) => LawyerCard(lawyer: topLawyers[i], horizontal: true),
                  ),
                ),
                const SizedBox(height: 24),

                // Top Rated
                Text('Top Rated Near You', style: AppTextStyles.heading3),
                const SizedBox(height: 12),
                ...topRated.map((l) => LawyerCard(lawyer: l)),
                const SizedBox(height: 20),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}