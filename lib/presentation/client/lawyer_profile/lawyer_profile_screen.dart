import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/lawyer_model.dart';
import '../../../data/models/review_model.dart';
import '../../../providers/lawyer_provider.dart';
import '../../shared/widgets/star_rating.dart';
import '../../shared/widgets/primary_button.dart';

class LawyerProfileScreen extends ConsumerWidget {
  final String lawyerId;
  const LawyerProfileScreen({super.key, required this.lawyerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ✅ Use lawyerDetailProvider — fetches full data including availability & fee
    final detailAsync = ref.watch(lawyerDetailProvider(lawyerId));

    return detailAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.navyPrimary,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 18, color: AppColors.white),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Lawyer Profile')),
        body: Center(child: Text('Failed to load: $e')),
      ),
      data: (lawyer) => _ProfileBody(lawyer: lawyer),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  final LawyerModel lawyer;
  const _ProfileBody({required this.lawyer});

  @override
  Widget build(BuildContext context) {
    // Reviews will come from your API — empty list until populated
    const List<ReviewModel> reviews = [];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(children: [
        CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 260,
              pinned: true,
              backgroundColor: AppColors.navyPrimary,
              leading: IconButton(
                onPressed: () => context.pop(),
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 18, color: AppColors.white),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppColors.navyPrimary, Color(0xFF1A2F6E)],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 80, 20, 16),
                    child:
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.gold, width: 3),
                        ),
                        child: ClipOval(
                            child: (lawyer.photoUrl != null &&
                                lawyer.photoUrl!.isNotEmpty)
                                ? Image.network(lawyer.photoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    _initAvatar(lawyer))
                                : _initAvatar(lawyer)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Row(children: [
                                  Expanded(
                                      child: Text(lawyer.name,
                                          style: AppTextStyles.heading3
                                              .copyWith(color: AppColors.white))),
                                  if (lawyer.isApproved)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.goldSurface,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.verified_rounded,
                                                color: AppColors.gold, size: 14),
                                            const SizedBox(width: 4),
                                            Text('Verified',
                                                style: AppTextStyles.caption.copyWith(
                                                    color: AppColors.gold,
                                                    fontWeight: FontWeight.w700)),
                                          ]),
                                    ),
                                ]),
                                const SizedBox(height: 4),
                                Text(lawyer.caseTypes.take(2).join(' • '),
                                    style: AppTextStyles.bodySmall
                                        .copyWith(color: AppColors.navyChip)),
                                const SizedBox(height: 6),
                                Row(children: [
                                  StarRating(rating: lawyer.rating, size: 14),
                                  const SizedBox(width: 6),
                                  Text('(${lawyer.reviewCount} reviews)',
                                      style: AppTextStyles.bodySmall
                                          .copyWith(color: AppColors.navyChip)),
                                ]),
                                const SizedBox(height: 4),
                                Row(children: [
                                  const Icon(Icons.location_on_rounded,
                                      color: AppColors.navyChip, size: 14),
                                  const SizedBox(width: 4),
                                  Text('${lawyer.city}, ${lawyer.state}',
                                      style: AppTextStyles.bodySmall
                                          .copyWith(color: AppColors.navyChip)),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: lawyer.isOnline
                                          ? AppColors.success
                                          : AppColors.slate500,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(lawyer.isOnline ? 'Online' : 'Offline',
                                      style: AppTextStyles.bodySmall.copyWith(
                                          color: lawyer.isOnline
                                              ? AppColors.success
                                              : AppColors.slate500)),
                                ]),
                              ])),
                    ]),
                  ),
                ]),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    _StatCard(
                        label: 'Experience',
                        value: Helpers.experienceText(lawyer.yearsOfExperience),
                        icon: Icons.workspace_premium_rounded),
                    const SizedBox(width: 10),
                    _StatCard(
                        label: 'Consultations',
                        value: '${lawyer.reviewCount}+',
                        icon: Icons.people_rounded),
                    const SizedBox(width: 10),
                    _StatCard(
                        label: 'Fee / Session',
                        value: Helpers.formatFee(lawyer.consultationFee),
                        icon: Icons.currency_rupee_rounded),
                  ]),
                  const SizedBox(height: 20),

                  _Section(
                      title: 'Practice Areas',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                        lawyer.caseTypes.map((c) => Chip(label: Text(c))).toList(),
                      )),
                  const SizedBox(height: 16),

                  _Section(
                      title: 'Courts Practices In',
                      child: lawyer.courts.isEmpty
                          ? Text('Not specified',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.slate500))
                          : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: lawyer.courts
                            .map((c) => Chip(
                          label: Text(c),
                          backgroundColor: AppColors.goldSurface,
                          labelStyle: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins'),
                          side: const BorderSide(
                              color: AppColors.gold, width: 0.5),
                        ))
                            .toList(),
                      )),
                  const SizedBox(height: 16),

                  _Section(
                      title: 'Languages',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: lawyer.languages
                            .map((l) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.infoLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(l,
                              style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.info,
                                  fontWeight: FontWeight.w600)),
                        ))
                            .toList(),
                      )),
                  const SizedBox(height: 16),

                  // ✅ Availability section — now shows real data
                  _Section(
                      title: 'Availability',
                      child: lawyer.workingDays.isEmpty && lawyer.timeSlots.isEmpty
                          ? Text('Not specified',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.slate500))
                          : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (lawyer.workingDays.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: lawyer.workingDays
                                  .map((d) => Container(
                                padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.successLight,
                                  borderRadius:
                                  BorderRadius.circular(20),
                                ),
                                child: Text(d,
                                    style: AppTextStyles.bodySmall
                                        .copyWith(
                                        color:
                                        AppColors.success,
                                        fontWeight:
                                        FontWeight.w600)),
                              ))
                                  .toList(),
                            ),
                          if (lawyer.timeSlots.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(children: [
                              const Icon(Icons.access_time_rounded,
                                  size: 14, color: AppColors.slate500),
                              const SizedBox(width: 4),
                              Text(
                                  '${lawyer.timeSlots.first.startTime} – ${lawyer.timeSlots.last.endTime}',
                                  style: AppTextStyles.bodySmall
                                      .copyWith(color: AppColors.slate500)),
                            ]),
                          ],
                        ],
                      )),
                  const SizedBox(height: 20),

                  if (reviews.isNotEmpty) ...[
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Client Reviews', style: AppTextStyles.heading3),
                          Text('${lawyer.reviewCount} reviews',
                              style: AppTextStyles.bodySmall),
                        ]),
                    const SizedBox(height: 12),
                    ...reviews.map((r) => _ReviewTile(review: r)),
                  ],
                ]),
              ),
            ),
          ],
        ),

        // ✅ Bottom bar — now shows real fee
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: BoxDecoration(
              color: AppColors.white,
              border: const Border(top: BorderSide(color: AppColors.divider)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                )
              ],
            ),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Helpers.formatFee(lawyer.consultationFee),
                            style: AppTextStyles.heading3
                                .copyWith(color: AppColors.navyButton)),
                        Text('per session', style: AppTextStyles.caption),
                      ])),
              Expanded(
                  child: GoldButton(
                    label: 'Book Consultation',
                    onPressed: () => context.push('/client/booking/${lawyer.id}'),
                  )),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _initAvatar(LawyerModel l) => Container(
    color: AppColors.navyChip,
    child: Center(
        child: Text(
          Helpers.initials(l.name),
          style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.navyLight,
              fontFamily: 'Poppins'),
        )),
  );
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _StatCard(
      {required this.label, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(children: [
        Icon(icon, color: AppColors.navyLight, size: 20),
        const SizedBox(height: 6),
        Text(value,
            style: AppTextStyles.heading4.copyWith(fontSize: 13),
            textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text(label,
            style: AppTextStyles.caption, textAlign: TextAlign.center),
      ]),
    ),
  );
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: AppTextStyles.heading4),
      const SizedBox(height: 10),
      child,
    ],
  );
}

class _ReviewTile extends StatelessWidget {
  final ReviewModel review;
  const _ReviewTile({required this.review});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.cardBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.divider),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.navyChip,
            child: Text(Helpers.initials(review.clientName),
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyLight,
                    fontFamily: 'Poppins'))),
        const SizedBox(width: 10),
        Expanded(
            child: Text(review.clientName,
                style: AppTextStyles.heading4.copyWith(fontSize: 14))),
        StarRating(
            rating: review.rating, size: 13, showNumber: false),
        const SizedBox(width: 4),
        Text(review.rating.toString(),
            style: AppTextStyles.bodySmall
                .copyWith(fontWeight: FontWeight.w700)),
      ]),
      if (review.comment != null) ...[
        const SizedBox(height: 8),
        Text(review.comment!,
            style:
            AppTextStyles.bodySmall.copyWith(color: AppColors.slate500)),
      ],
      const SizedBox(height: 4),
      Text(Helpers.timeAgo(review.createdAt),
          style: AppTextStyles.caption),
    ]),
  );
}