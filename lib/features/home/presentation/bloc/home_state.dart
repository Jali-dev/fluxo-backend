import 'package:equatable/equatable.dart';
import 'package:fluxo/features/home/domain/entities/video_entity.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {}

class HomeLoading extends HomeState {}

class HomeVideoLoaded extends HomeState {
  final List<VideoEntity> videos;
  final String pageUrl;

  HomeVideoLoaded(VideoEntity video, {this.pageUrl = ''}) : videos = [video];

  const HomeVideoLoaded.fromVideos(this.videos, {required this.pageUrl})
      : assert(videos.length > 0);

  VideoEntity get video => videos.isEmpty
      ? throw StateError('HomeVideoLoaded requires at least one video')
      : videos.first;

  @override
  List<Object?> get props => [videos, pageUrl];
}

class HomeSniffing extends HomeState {
  final String message;
  const HomeSniffing(this.message);

  @override
  List<Object?> get props => [message];
}

class HomeError extends HomeState {
  final String message;
  final String? pageUrl;
  final bool requiresInteraction;

  const HomeError(
    this.message, {
    this.pageUrl,
    this.requiresInteraction = false,
  });

  @override
  List<Object?> get props => [message, pageUrl, requiresInteraction];
}
