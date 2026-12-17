import 'package:flutter_test/flutter_test.dart';
import 'package:voltkit_live/rtc/quality.dart';
import 'package:voltkit_rtc/voltkit_rtc.dart' show VideoQuality;

void main() {
  test('a host sends 720p, and 480p in a room of more than six', () {
    expect(roomQuality(isHost: true, seats: 4), VideoQuality.p720);
    expect(roomQuality(isHost: true, seats: 6), VideoQuality.p720);
    expect(roomQuality(isHost: true, seats: 9), VideoQuality.p480);
  });

  test('a co-host sends 480p', () {
    for (final seats in [4, 6, 9]) {
      expect(roomQuality(isHost: false, seats: seats), VideoQuality.p480);
    }
  });

  test('a phone with little memory is held to its cap, and never raised to it', () {
    expect(roomQuality(isHost: true, seats: 4, cap: VideoQuality.p480), VideoQuality.p480);
    expect(roomQuality(isHost: true, seats: 4, cap: VideoQuality.p720), VideoQuality.p720);
    expect(roomQuality(isHost: false, seats: 4, cap: VideoQuality.p720), VideoQuality.p480);
    expect(withinPhone(VideoQuality.p720, VideoQuality.p480), VideoQuality.p480);
    expect(withinPhone(VideoQuality.p720, null), VideoQuality.p720);
  });
}
