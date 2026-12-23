import 'package:video_player/video_player.dart';

import 'video_controller_factory_io.dart'
    if (dart.library.js_interop) 'video_controller_factory_web.dart' as impl;

VideoPlayerController? createLocalVideoController(String localFilePath) =>
    impl.createLocalController(localFilePath);
