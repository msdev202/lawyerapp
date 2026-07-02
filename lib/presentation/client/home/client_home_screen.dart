import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/route_names.dart';
import '../../../core/utils/helpers.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/lawyer_provider.dart';

// ✅ Category names now match the actual practice area labels stored in the DB
const List<Map<String, dynamic>> _categories = [
  {'name': 'Criminal Law',         'icon': Icons.gavel_rounded,           'color': 0xFFD84040},
  {'name': 'Civil Litigation',     'icon': Icons.account_balance_rounded, 'color': 0xFF0EA5E9},
  {'name': 'Family Law',           'icon': Icons.family_restroom_rounded, 'color': 0xFF1876D1},
  {'name': 'Corporate Law',        'icon': Icons.business_rounded,        'color': 0xFF8B5CF6},
  {'name': 'Consumer Complaints',  'icon': Icons.shopping_bag_rounded,    'color': 0xFF0D9488},
  {'name': 'Property Disputes',    'icon': Icons.home_work_rounded,       'color': 0xFF1A9E6B},
  {'name': 'Tax Law',              'icon': Icons.calculate_rounded,       'color': 0xFFB45309},
  {'name': 'Immigration Law',      'icon': Icons.flight_rounded,          'color': 0xFF0EA5E9},
];

class ClientHomeScreen extends ConsumerStatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Always refetch so a newly registered/approved lawyer appears
      // without requiring the client to fully restart the app.
      ref.read(lawyerProvider.notifier).loadApprovedLawyers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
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
                      Text('${Helpers.greeting()},',
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.navyChip)),
                      Text(user?.name ?? 'User',
                          style: AppTextStyles.heading2.copyWith(color: AppColors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ])),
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
                  boxShadow: [BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8, offset: const Offset(0, 2))],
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

                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Top Services', style: AppTextStyles.heading3),
                  TextButton(
                    onPressed: () => context.push(RouteNames.clientServices),
                    child: Text('See All', style: AppTextStyles.goldAccent),
                  ),
                ]),
                const SizedBox(height: 12),

                SizedBox(
                  height: 110,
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
                          SizedBox(
                            width: 64,
                            child: Text(cat['name'] as String,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.caption.copyWith(color: AppColors.slate900),
                                maxLines: 2),
                          ),
                        ]),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}