part of 'link_shortener_bloc.dart';

class LinkShortenerStateFactory {
  static LinkShortenerState initial() => LinkShortenerInitial();

  static LinkShortenerState loading() => LinkShortenerLoading();

  static LinkShortenerState loaded(List<UrlAlias> history) =>
      LinkShortenerLoaded(history: history);

  static LinkShortenerState error(
    String message, {
    List<UrlAlias> history = const [],
  }) => LinkShortenerError(message, history: history);
}

abstract class LinkShortenerState extends Equatable {
  const LinkShortenerState();

  List<UrlAlias> get getHistory => [];

  @override
  List<Object> get props => [];
}

class LinkShortenerInitial extends LinkShortenerState {}

class LinkShortenerLoading extends LinkShortenerState {}

class LinkShortenerLoaded extends LinkShortenerState {
  const LinkShortenerLoaded({required this.history});

  final List<UrlAlias> history;

  @override
  List<Object> get props => [history];
}

class LinkShortenerError extends LinkShortenerState {
  const LinkShortenerError(this.message, {this.history = const []});

  final String message;
  final List<UrlAlias> history;

  @override
  List<Object> get props => [message, history];
}
