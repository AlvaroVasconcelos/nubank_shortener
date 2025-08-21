import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/l10n.dart';
import '../../domain/entities/url_alias.dart';
import '../../domain/usecases/create_alias.dart';
import '../../domain/usecases/get_history.dart';

part 'link_shortener_event.dart';
part 'link_shortener_state.dart';

class LinkShortenerBloc extends Bloc<LinkShortenerEvent, LinkShortenerState> {
  LinkShortenerBloc({
    required this.createAlias,
    required this.getHistory,
    required this.l10n,
  }) : super(LinkShortenerStateFactory.initial()) {
    on<CreateAliasEvent>(_onCreateAlias);
    on<GetHistoryEvent>(_onGetHistory);
    on<GetLastHistoryEvent>(_onGetLastHistory);
  }

  final CreateAlias createAlias;
  final GetHistory getHistory;
  final AppLocalizations l10n;

  Future<void> _onCreateAlias(
    CreateAliasEvent event,
    Emitter<LinkShortenerState> emit,
  ) async {
    emit(LinkShortenerStateFactory.loading());

    final result = await createAlias(event.url);
    await result.when(
      success: (urlAlias) {
        add(GetLastHistoryEvent());
      },
      failure: (exception, message) {
        final errorState = LinkShortenerStateFactory.error(
          message ?? 'An unexpected error occurred',
          history: state.getHistory,
        );
        emit(errorState);
      },
    );
  }

  Future<void> _onGetHistory(
    GetHistoryEvent event,
    Emitter<LinkShortenerState> emit,
  ) async {
    emit(LinkShortenerStateFactory.loading());
    final historyResult = await getHistory();

    historyResult.when(
      success: (history) {
        emit(LinkShortenerStateFactory.loaded(history));
      },
      failure: (exception, message) {
        final errorState = LinkShortenerStateFactory.error(
          message ?? 'An unexpected error occurred',
          history: state.getHistory,
        );
        emit(errorState);
      },
    );
  }

  Future<void> _onGetLastHistory(
    GetLastHistoryEvent event,
    Emitter<LinkShortenerState> emit,
  ) async {
    emit(LinkShortenerStateFactory.loading());
    final historyResult = await getHistory();
    historyResult.when(
      success: (history) {
        final lastMessage = [history.last];
        emit(LinkShortenerStateFactory.loaded(lastMessage));
      },
      failure: (exception, message) {
        final errorState = LinkShortenerStateFactory.error(
          message ?? 'An unexpected error occurred',
          history: state.getHistory,
        );
        emit(errorState);
      },
    );
  }
}
