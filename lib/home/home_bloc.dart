import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/sports_api_repository.dart';

sealed class HomeEvent {
  const HomeEvent();
}

final class HomeStarted extends HomeEvent {
  const HomeStarted();
}

final class CricketDataRequested extends HomeEvent {
  const CricketDataRequested();
}

final class ScorecardRequested extends HomeEvent {
  const ScorecardRequested(this.fixtureId);

  final int fixtureId;
}

class HomeState {
  const HomeState({
    this.liveMatches = const [],
    this.iccFixtures = const [],
    this.scorecard,
    this.scorecardFixtureId,
    this.isLiveLoading = false,
    this.areFixturesLoading = false,
    this.isScorecardLoading = false,
    this.liveError,
    this.fixturesError,
    this.scorecardError,
  });

  final List<Map<String, dynamic>> liveMatches;
  final List<Map<String, dynamic>> iccFixtures;
  final Map<String, dynamic>? scorecard;
  final int? scorecardFixtureId;
  final bool isLiveLoading;
  final bool areFixturesLoading;
  final bool isScorecardLoading;
  final String? liveError;
  final String? fixturesError;
  final String? scorecardError;

  HomeState copyWith({
    List<Map<String, dynamic>>? liveMatches,
    List<Map<String, dynamic>>? iccFixtures,
    Map<String, dynamic>? scorecard,
    int? scorecardFixtureId,
    bool? isLiveLoading,
    bool? areFixturesLoading,
    bool? isScorecardLoading,
    String? liveError,
    String? fixturesError,
    String? scorecardError,
    bool clearLiveError = false,
    bool clearFixturesError = false,
    bool clearScorecardError = false,
  }) {
    final changingScorecard =
        scorecardFixtureId != null &&
        scorecardFixtureId != this.scorecardFixtureId;
    return HomeState(
      liveMatches: liveMatches ?? this.liveMatches,
      iccFixtures: iccFixtures ?? this.iccFixtures,
      scorecard: scorecard ?? (changingScorecard ? null : this.scorecard),
      scorecardFixtureId: scorecardFixtureId ?? this.scorecardFixtureId,
      isLiveLoading: isLiveLoading ?? this.isLiveLoading,
      areFixturesLoading: areFixturesLoading ?? this.areFixturesLoading,
      isScorecardLoading: isScorecardLoading ?? this.isScorecardLoading,
      liveError: clearLiveError ? null : liveError ?? this.liveError,
      fixturesError: clearFixturesError
          ? null
          : fixturesError ?? this.fixturesError,
      scorecardError: clearScorecardError
          ? null
          : scorecardError ?? this.scorecardError,
    );
  }
}

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({required this.repository}) : super(const HomeState()) {
    on<HomeStarted>(_onHomeStarted);
    on<CricketDataRequested>(_onCricketDataRequested);
    on<ScorecardRequested>(_onScorecardRequested);
  }

  final SportsApiRepository repository;

  Future<void> _onHomeStarted(
    HomeStarted event,
    Emitter<HomeState> emit,
  ) async {
    if (state.isLiveLoading) return;
    if (!repository.isConfigured) {
      emit(
        state.copyWith(liveError: 'The cricket feed has not been configured.'),
      );
      return;
    }
    emit(state.copyWith(isLiveLoading: true, clearLiveError: true));
    try {
      final matches = await repository.fetchLiveScores();
      emit(state.copyWith(liveMatches: matches, isLiveLoading: false));
    } catch (error) {
      emit(state.copyWith(isLiveLoading: false, liveError: _feedError(error)));
    }
  }

  Future<void> _onCricketDataRequested(
    CricketDataRequested event,
    Emitter<HomeState> emit,
  ) async {
    if (state.areFixturesLoading) return;
    if (!repository.isConfigured) {
      emit(
        state.copyWith(
          fixturesError: 'The cricket feed has not been configured.',
        ),
      );
      return;
    }
    emit(state.copyWith(areFixturesLoading: true, clearFixturesError: true));
    try {
      final fixtures = await repository.fetchIccFixtures(
        startDate: DateTime.now().toUtc(),
      );
      emit(state.copyWith(iccFixtures: fixtures, areFixturesLoading: false));
    } catch (error) {
      emit(
        state.copyWith(
          areFixturesLoading: false,
          fixturesError: _feedError(error),
        ),
      );
    }
  }

  Future<void> _onScorecardRequested(
    ScorecardRequested event,
    Emitter<HomeState> emit,
  ) async {
    if (state.isScorecardLoading &&
        state.scorecardFixtureId == event.fixtureId) {
      return;
    }
    emit(
      state.copyWith(
        isScorecardLoading: true,
        scorecardFixtureId: event.fixtureId,
        clearScorecardError: true,
      ),
    );
    try {
      final scorecard = await repository.fetchScorecard(event.fixtureId);
      if (state.scorecardFixtureId == event.fixtureId) {
        emit(state.copyWith(scorecard: scorecard, isScorecardLoading: false));
      }
    } catch (error) {
      if (state.scorecardFixtureId == event.fixtureId) {
        emit(
          state.copyWith(
            isScorecardLoading: false,
            scorecardError: _feedError(error),
          ),
        );
      }
    }
  }

  String _feedError(Object error) => error is SportsApiException
      ? error.message
      : 'The cricket feed returned an unexpected response. Try again shortly.';
}
