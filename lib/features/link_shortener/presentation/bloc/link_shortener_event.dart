part of 'link_shortener_bloc.dart';

abstract class LinkShortenerEvent extends Equatable {
  const LinkShortenerEvent();

  @override
  List<Object> get props => [];
}

class CreateAliasEvent extends LinkShortenerEvent {
  const CreateAliasEvent(this.url);

  final String url;

  @override
  List<Object> get props => [url];
}

class GetHistoryEvent extends LinkShortenerEvent {}

class GetLastHistoryEvent extends LinkShortenerEvent {}
