import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/appointment_model.dart';
import '../data/repositories/appointment_repository.dart';
import '../core/utils/enums.dart';
import 'auth_provider.dart';

// ── Repository ────────────────────────────────────────────────────────────────

final appointmentRepositoryProvider =
Provider((_) => AppointmentRepository());

// ── State ─────────────────────────────────────────────────────────────────────

class AppointmentState {
  final List<AppointmentModel> appointments;
  final bool isLoading;
  final String? error;

  const AppointmentState({
    this.appointments = const [],
    this.isLoading = false,
    this.error,
  });

  AppointmentState copyWith({
    List<AppointmentModel>? appointments,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AppointmentState(
      appointments: appointments ?? this.appointments,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class AppointmentNotifier extends StateNotifier<AppointmentState> {
  final AppointmentRepository _repo;
  final Ref _ref;

  AppointmentNotifier(this._repo, this._ref) : super(const AppointmentState());

  /// Loads appointments for the currently logged-in user.
  /// Automatically uses the correct endpoint based on role.
  Future<void> loadAppointments() async {
    final authState = _ref.read(authProvider);
    final uid  = authState.user?.id;
    final role = authState.role;
    if (uid == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = role == UserRole.lawyer
          ? await _repo.getLawyerAppointments(uid)
          : await _repo.getClientAppointments(uid);

      state = state.copyWith(isLoading: false, appointments: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Books a new appointment. Adds it to the local list on success.
  Future<AppointmentModel?> bookAppointment({
    required String lawyerId,
    required String lawyerName,
    required DateTime date,
    required String timeSlot,
    required ConsultationType consultationType,
    required double fee,
    String? paymentId,
  }) async {
    final authState = _ref.read(authProvider);
    final clientId   = authState.user?.id ?? '';
    final clientName = authState.user?.name ?? '';

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final appointment = await _repo.bookAppointment(
        clientId: clientId,
        clientName: clientName,
        lawyerId: lawyerId,
        lawyerName: lawyerName,
        date: date,
        timeSlot: timeSlot,
        consultationType: consultationType,
        fee: fee,
        paymentId: paymentId,
      );
      state = state.copyWith(
        isLoading: false,
        appointments: [...state.appointments, appointment],
      );
      return appointment;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final appointmentProvider =
StateNotifierProvider<AppointmentNotifier, AppointmentState>((ref) {
  return AppointmentNotifier(ref.read(appointmentRepositoryProvider), ref);
});

// ── Convenience selectors ─────────────────────────────────────────────────────

final upcomingAppointmentsProvider = Provider<List<AppointmentModel>>((ref) {
  return ref
      .watch(appointmentProvider)
      .appointments
      .where((a) =>
  a.status == AppointmentStatus.confirmed &&
      a.appointmentDate.isAfter(DateTime.now()))
      .toList()
    ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
});

final pastAppointmentsProvider = Provider<List<AppointmentModel>>((ref) {
  return ref
      .watch(appointmentProvider)
      .appointments
      .where((a) => a.status == AppointmentStatus.completed)
      .toList()
    ..sort((a, b) => b.appointmentDate.compareTo(a.appointmentDate));
});

final cancelledAppointmentsProvider = Provider<List<AppointmentModel>>((ref) {
  return ref
      .watch(appointmentProvider)
      .appointments
      .where((a) => a.status == AppointmentStatus.cancelled)
      .toList();
});
