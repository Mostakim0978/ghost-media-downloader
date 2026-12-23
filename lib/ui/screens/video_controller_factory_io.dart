import 'dart:io';
import 'package:video_player/video_player.dart';

VideoPlayerController? createLocalController(String localFilePath) {
  final file = File(localFilePath);
  if (!file.existsSync()) return null;
  return VideoPlayerController.file(file);
}
