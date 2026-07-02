import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/enums.dart';
import '../../../core/Services/api_client.dart';
import '../../../data/models/appointment_model.dart';
import '../../../providers/appointment_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../shared/widgets/status_badge.dart';

class LawyerAppointmentsScreen extends ConsumerStatefulWidget {
  const LawyerAppointmentsScreen({super.key});

  @override
  ConsumerState<LawyerAppointmentsScreen> createState() =>
      _LawyerAppointmentsScreenState();
}

class _LawyerAppointmentsScreenState
    extends ConsumerState<LawyerAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appointmentProvider.notifier).loadAppointments();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apptState = ref.watch(appointmentProvider);
    final all = apptState.appointments;
    final isLoading = apptState.isLoading;
    final error = apptState.error;
    final authUser = ref.watch(authProvider).user;

    // Pending = client booked, waiting for lawyer to confirm
    final pending = all
        .where((a) => a.status == AppointmentStatus.pending)
        .toList()
      ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));

    // Confirmed/upcoming
    final confirmed = all
        .where((a) =>
    a.status == AppointmentStatus.confirmed &&
        a.appointmentDate.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));

    // Past (completed + cancelled + past confirmed)
    final past = all
        .where((a) =>
    a.status == AppointmentStatus.completed ||
        a.status == AppointmentStatus.cancelled ||
        (a.status == AppointmentStatus.confirmed &&
            !a.appointmentDate.isAfter(DateTime.now())))
        .toList()
      ..sort((a, b) => b.appointmentDate.compareTo(a.appointmentDate));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Appointments'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.read(appointmentProvider.notifier).loadAppointments(),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.gold,
          unselectedLabelColor: AppColors.navyChip,
          indicatorColor: AppColors.gold,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 13, fontFamily: 'Poppins'),
          unselectedLabelStyle:
          const TextStyle(fontSize: 13, fontFamily: 'Poppins'),
          tabs: [
            Tab(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Pending'),
                if (pending.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: AppColors.warning,
                        borderRadius: BorderRadius.circular(10)),
                    child: Text('${pending.length}',
                        style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
                  ),
                ]
              ]),
            ),
            Tab(text: 'Confirmed (${confirmed.length})'),
            Tab(text: 'Past (${past.length})'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? _ErrorView(
        error: error,
        uid: authUser?.id ?? 'unknown',
        onRetry: () =>
            ref.read(appointmentProvider.notifier).loadAppointments(),
      )
          : TabBarView(
        controller: _tab,
        children: [
          _BookingList(appointments: pending, showActions: true),
          _BookingList(appointments: confirmed, showActions: false),
          _BookingList(appointments: past, showActions: false),
        ],
      ),
    );
  }
}

// ── Error view ────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final String uid;
  final VoidCallback onRetry;
  const _ErrorView(
      {required this.error, required this.uid, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.cloud_off_rounded,
              size: 56, color: AppColors.slate300),
          const SizedBox(height: 16),
          Text('Could not load appointments',
              style: AppTextStyles.heading4, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(error,
              style:
              AppTextStyles.bodySmall.copyWith(color: AppColors.slate500),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          // Show lawyer ID so they can debug UID mismatch
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: AppColors.slate100,
                borderRadius: BorderRadius.circular(8)),
            child: Text('Lawyer ID: $uid',
                style: AppTextStyles.caption
                    .copyWith(color: AppColors.slate500, fontFamily: 'monospace'),
                textAlign: TextAlign.center),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navyButton,
              foregroundColor: AppColors.white,
              padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── List ──────────────────────────────────────────────────────────────────────

class _BookingList extends ConsumerWidget {
  final List<AppointmentModel> appointments;
  final bool showActions;
  const _BookingList({required this.appointments, required this.showActions});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (appointments.isEmpty) {
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.calendar_today_rounded,
                size: 56, color: AppColors.slate200),
            const SizedBox(height: 14),
            Text(
              showActions ? 'No pending requests' : 'Nothing here yet',
              style: AppTextStyles.heading4.copyWith(color: AppColors.slate500),
            ),
            if (showActions) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'When a client books you, it will appear here for your approval.',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate400),
                  textAlign: TextAlign.center,
                ),
              ),
            ]
          ]));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (_, i) => _BookingCard(
        apt: appointments[i],
        showActions: showActions,
      ),
    );
  }
}

// ── Card ──────────────────────────────────────────────────────────────────────

class _BookingCard extends ConsumerStatefulWidget {
  final AppointmentModel apt;
  final bool showActions;
  const _BookingCard({required this.apt, required this.showActions});

  @override
  ConsumerState<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends ConsumerState<_BookingCard> {
  bool _isLoading = false;

  Future<void> _updateStatus(String bookingId, String newStatus) async {
    setState(() => _isLoading = true);
    try {
      // BUG FIX: Reject was previously sent to /booking/approve with a
      // 'status' field the backend doesn't read — meaning Reject was
      // silently approving the booking. Approve and Reject now hit their
      // own correct endpoints.
      if (newStatus == 'CONFIRMED') {
        await ApiClient.approveBooking(bookingId);
      } else {
        await ApiClient.rejectBooking(bookingId);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(newStatus == 'CONFIRMED'
              ? '✅ Booking confirmed!'
              : '❌ Booking rejected'),
          backgroundColor:
          newStatus == 'CONFIRMED' ? AppColors.success : AppColors.danger,
        ));
        ref.read(appointmentProvider.notifier).loadAppointments();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed: ${e.toString()}'),
          backgroundColor: AppColors.danger,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apt = widget.apt;
    final typeIcons = {
      ConsultationType.video: Icons.videocam_rounded,
      ConsultationType.audio: Icons.phone_rounded,
      ConsultationType.chat: Icons.chat_bubble_rounded,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.showActions
              ? AppColors.warning.withOpacity(0.5)
              : AppColors.divider,
          width: widget.showActions ? 1.5 : 1,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: AppColors.navyChip,
                  borderRadius: BorderRadius.circular(12)),
              child: Center(
                child: Text(
                  Helpers.initials(apt.clientName.isNotEmpty
                      ? apt.clientName
                      : 'Client'),
                  style: const TextStyle(
                      color: AppColors.navyButton,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      fontFamily: 'Poppins'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          apt.clientName.isNotEmpty ? apt.clientName : 'Client',
                          style: AppTextStyles.heading4),
                      const SizedBox(height: 2),
                      Text(
                          'ID: ${apt.id.length > 8 ? apt.id.substring(0, 8) : apt.id}...',
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.slate400)),
                    ])),
            StatusBadge.fromAppointmentStatus(apt.status),
          ]),
        ),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Divider(height: 20),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: Column(children: [
            _DetailRow(
              icon: Icons.calendar_today_rounded,
              label: 'Date',
              value: Helpers.formatDate(apt.appointmentDate),
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: Icons.access_time_rounded,
              label: 'Time',
              value: apt.timeSlot,
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: typeIcons[apt.consultationType]!,
              label: 'Mode',
              value: apt.consultationType.label,
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: Icons.currency_rupee_rounded,
              label: 'Fee',
              value: Helpers.formatFee(apt.fee),
              valueColor: AppColors.navyButton,
            ),
          ]),
        ),

        // Approve / Reject for pending bookings
        if (widget.showActions) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 20),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _isLoading
                ? const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: CircularProgressIndicator(),
                ))
                : Row(children: [
              Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateStatus(apt.id, 'CANCELLED'),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
              const SizedBox(width: 12),
              Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _updateStatus(apt.id, 'CONFIRMED'),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
            ]),
          ),
        ] else ...[
          if (apt.status == AppointmentStatus.confirmed && apt.canJoin) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Divider(height: 20),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.videocam_rounded, size: 16),
                  label: const Text('Join Call Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ),
          ] else
            const SizedBox(height: 16),
        ],
      ]),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 16, color: AppColors.slate400),
    const SizedBox(width: 8),
    Text('$label: ',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500)),
    Expanded(
      child: Text(value,
          style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.slate900)),
    ),
  ]);
}