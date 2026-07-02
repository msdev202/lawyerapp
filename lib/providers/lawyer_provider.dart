import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/lawyer_model.dart';
import '../data/repositories/lawyer_repository.dart';

// ── Repository singleton ─────────────────────────────────────────────────────

final lawyerRepositoryProvider = Provider((_) => LawyerRepository());

// ── Single lawyer detail provider (fetches full data including availability) ──

final lawyerDetailProvider =
FutureProvider.family<LawyerModel, String>((ref, lawyerId) async {
  final repo = ref.watch(lawyerRepositoryProvider);
  return repo.getLawyerById(lawyerId);
});

// ── Lawyer filter ─────────────────────────────────────────────────────────────

class LawyerFilter {
  final String? caseType;
  final double? minRating;
  final double? maxFee;
  final String? language;
  final String sortBy;

  const LawyerFilter({
    this.caseType,
    this.minRating,
    this.maxFee,
    this.language,
    this.sortBy = 'rating',
  });
}

// ── State ─────────────────────────────────────────────────────────────────────

class LawyerState {
  final List<LawyerModel> all;
  final List<LawyerModel> filtered;
  final LawyerFilter filter;
  final String searchQuery;
  final bool isLoading;
  final String? error;

  const LawyerState({
    this.all = const [],
    this.filtered = const [],
    this.filter = const LawyerFilter(),
    this.searchQuery = '',
    this.isLoading = false,
    this.error,
  });
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class LawyerNotifier extends StateNotifier<LawyerState> {
  LawyerNotifier(this._repo) : super(const LawyerState());

  final LawyerRepository _repo;

  /// Call once on app start (after login) to load approved lawyers from API.
  Future<void> loadApprovedLawyers() async {
    state = LawyerState(isLoading: true);
    try {
      final lawyers = await _repo.getApprovedLawyers();
      state = LawyerState(all: lawyers, filtered: lawyers);
    } catch (e) {
      state = LawyerState(error: e.toString());
    }
  }

  void search(String query) {
    final q = query.toLowerCase();
    state = LawyerState(
      all: state.all,
      searchQuery: query,
      filter: state.filter,
      filtered: state.all.where((l) {
        return l.name.toLowerCase().contains(q) ||
            l.caseTypes.any((c) => c.toLowerCase().contains(q)) ||
            l.city.toLowerCase().contains(q);
      }).toList(),
    );
  }

  void filterByCaseType(String caseType) {
    if (caseType.isEmpty) {
      resetFilter();
      return;
    }
    final q = caseType.toLowerCase().trim();
    final filtered =
    state.all.where((l) => _matchesCaseType(l.caseTypes, q)).toList();
    state = LawyerState(
        all: state.all,
        filtered: filtered,
        filter: LawyerFilter(caseType: caseType));
  }

  static bool _matchesCaseType(List<String> caseTypes, String query) {
    const aliases = <String, List<String>>{
      'criminal': ['criminal law'],
      'civil': ['civil litigation'],
      'family': ['family law', 'divorce cases'],
      'corporate': ['corporate law'],
      'tax': ['tax law'],
      'labour': ['labour law', 'employment law'],
      'property': ['property disputes', 'real estate law'],
      'ip': ['intellectual property'],
      'constitutional': ['constitutional law'],
    };

    for (final raw in caseTypes) {
      final tag = raw.toLowerCase().trim();
      if (query.contains(tag) || tag.contains(query)) return true;
      final mapped = aliases[tag];
      if (mapped != null &&
          mapped.any(
                  (m) => m == query || query.contains(m) || m.contains(query))) {
        return true;
      }
    }
    return false;
  }

  void resetFilter() {
    state = LawyerState(all: state.all, filtered: state.all);
  }

  void setLawyers(List<LawyerModel> lawyers) {
    final approved = lawyers.where((l) => l.isApproved).toList();
    state = LawyerState(all: approved, filtered: approved);
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final lawyerProvider =
StateNotifierProvider<LawyerNotifier, LawyerState>((ref) {
  final repo = ref.watch(lawyerRepositoryProvider);
  return LawyerNotifier(repo);
});