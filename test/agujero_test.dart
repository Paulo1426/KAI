import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai/widgets/agujero_negro.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _VideoFalso extends VideoPlayerPlatform {
  @override
  Future<void> init() async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async => 1;
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => Stream.value(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(seconds: 4),
      size: const Size(460, 486),
    ),
  );
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const ColoredBox(key: Key('video'), color: Colors.orange);
  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> play(int playerId) async {}
  @override
  Future<void> pause(int playerId) async {}
  @override
  Future<void> dispose(int playerId) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
}

void main() {
  testWidgets('el video queda centrado y más ancho que la pantalla', (
    tester,
  ) async {
    VideoPlayerPlatform.instance = _VideoFalso();
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Stack(fit: StackFit.expand, children: [AgujeroNegro()]),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    final video = tester.getRect(find.byKey(const Key('video')));
    expect(video.width, 480);
    expect(video.center, const Offset(200, 450));

    await tester.pumpWidget(const SizedBox());
  });
}
