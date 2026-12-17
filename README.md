# VoltKit Flutter

A complete live social app built on [VoltKit RTC](https://voltkit.in/rtc/flutter), written to be read. It has video rooms, audio rooms with
seats, random 1v1 video calls, room chat, direct messages, moderation and SVGA gifts, all on
[`voltkit_rtc`](https://pub.dev/packages/voltkit_rtc).

Use it two ways: run it to see what VoltKit does, or open the file for the feature you need and copy the approach into your own app.

## Start here

| I want to... | Read |
| --- | --- |
| Run this app | [Run it](#run-it), below |
| Add VoltKit to my own Flutter app, step by step | [Integrate VoltKit into your app](docs/integrate-into-your-app.md) |
| Build seats, roles, moderation, chat, gifts, 1v1 calls and DMs | [Build the features](docs/build-the-features.md) |
| Find the code for one feature | [Where each feature lives](#where-each-feature-lives), below |
| Build the backend that hands out tokens | [voltkit-rtc-backend-demo](https://github.com/voltkit-rtc/voltkit-rtc-backend-demo) and its [server SDK guide](https://github.com/voltkit-rtc/voltkit-rtc-backend-demo/blob/main/docs/voltkit-server-sdk.md) |
| Read VoltKit's own Flutter guide | [voltkit.in/docs/flutter-sdk](https://voltkit.in/docs/flutter-sdk) |

## The same app on every platform

All three run on one backend and can share a room.

| | Repo |
| --- | --- |
| Backend (Node.js) | [voltkit-rtc-backend-demo](https://github.com/voltkit-rtc/voltkit-rtc-backend-demo) |
| React Native | [react-native-example-audio-video](https://github.com/voltkit-rtc/react-native-example-audio-video) |
| Flutter (this one) | [flutter-demo-app](https://github.com/voltkit-rtc/flutter-demo-app) |
| Kotlin, Android | [android-kotlin-demo-app](https://github.com/voltkit-rtc/android-kotlin-demo-app) |

## Run it

You need Flutter 3.47 or newer and the Android SDK. An Android phone is best: an emulator's microphone is silent and its cameras are simulated.

```bash
git clone https://github.com/voltkit-rtc/flutter-demo-app.git
cd flutter-demo-app
flutter pub get
flutter run
```

That runs against the hosted demo backend, so there is nothing else to set up. To use your own, run the
[backend](https://github.com/voltkit-rtc/voltkit-rtc-backend-demo#run-it) and point the app at it:

```bash
flutter run --dart-define=API_URL=https://api.example.com
```

> [!NOTE]
> Your VoltKit secret stays on the backend. The app only ever receives short-lived tokens.

## Where each feature lives

| Feature | Code | VoltKit APIs it shows |
| --- | --- | --- |
| Joining and leaving a room | [`lib/screens/room_screen.dart`](lib/screens/room_screen.dart) | `onClosed`, `ClosedReason` |
| Everything a room does | [`lib/rtc/room_engine.dart`](lib/rtc/room_engine.dart) | `StreamClient`, `connect`, `publish`, `onTrack`, `onTokenExpiring`, `updateToken` |
| Video cards | [`lib/components/room/stage_video.dart`](lib/components/room/stage_video.dart) | `onActiveSpeakers`, `onStreamFallback` |
| Drawing video | [`lib/rtc/video_views.dart`](lib/rtc/video_views.dart) | `RTCVideoRenderer`, `setVideoView`, `clearVideoView` |
| Audio seats | [`lib/components/room/stage_audio.dart`](lib/components/room/stage_audio.dart) | `onActiveSpeakers` |
| Seats | [`lib/rtc/seats.dart`](lib/rtc/seats.dart) | `claim`, `release`, `blockSlot`, `onClaimChanged` |
| Who may do what | [`lib/rtc/permissions.dart`](lib/rtc/permissions.dart) | The four roles |
| Moderation | [`lib/components/room/sheets.dart`](lib/components/room/sheets.dart) | `forceMute`, `kick`, `promote`, `muteChat`, `deleteMessage` |
| Permissions and consent | [`lib/rtc/consent.dart`](lib/rtc/consent.dart) | Asked before going on air, never for viewers |
| Error messages | [`lib/rtc/errors.dart`](lib/rtc/errors.dart) | `RpcError`, `isTerminalError`, `ClosedReason` |
| 1v1 calls | [`lib/screens/match_screen.dart`](lib/screens/match_screen.dart) | A room per call, `onParticipantLeft` |
| Room chat and hearts | [`lib/components/room/chat.dart`](lib/components/room/chat.dart), [`reactions.dart`](lib/components/room/reactions.dart) | `sendMessage`, `getMessages`, ephemeral messages |
| Lounge and direct messages | [`lib/screens/chat_screens.dart`](lib/screens/chat_screens.dart) | `ChatClient` |
| SVGA gifts and entrance effects | [`lib/gifts/`](lib/gifts/) | Gift messages sent by the backend |
| Staying alive in the background | [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml), [`lib/rtc/room_engine.dart`](lib/rtc/room_engine.dart) | The SDK's call service: `CallServiceOptions`, `pauseCameraInBackground` |
| Camera quality | [`lib/rtc/quality.dart`](lib/rtc/quality.dart) | `VideoPublishOptions.quality`, `deviceClass` |

## How a room works

Everything VoltKit lives in one class, [`RoomEngine`](lib/rtc/room_engine.dart). Widgets draw its state and call its methods, and hold no SDK logic.

**Wire events before connecting.** Tracks that are already live arrive during `connect()`.

**The host's client grants seats.** Only a host may promote, so a viewer raises a hand and the host's app claims the seat, then promotes:

```dart
await client.raiseHand(metadata: {'requestRole': 'cohost', 'slot': 'seat-3'});   // viewer

await client.claim('seat-3', identity: viewer);                                  // host: if the seat has gone, nothing has happened yet
await client.promote(viewer, Role.cohost);
```

**Publish when `onRoleChanged` names you.** A promotion can move the client to another server, so `publish()` can fail with `disconnected`. Try again once
`connectionState` is `connected`. `_checkOnAir` in the engine does this, and keeps what the person wants apart from whether they are publishing.

**Remember to leave.** `close()` releases the camera, the microphone and the socket. A closed client stays closed, so rejoining makes a new `StreamClient`.

## Good to know

| Thing | Why |
| --- | --- |
| `StreamClient.configureAndroidAudio()` is the first line of `main()` | It selects WebRTC's own echo canceller, tuned for the loudspeaker on phones whose own canceller is Android's software one (0.9.17), and WebRTC takes that setting only when it starts. Never call flutter_webrtc's `WebRTC.initialize` after it: that wipes the tuning |
| Room menu → Copy a sound report | Copies what VoltKit asks for with an echo report: the phone, Android version, where the sound plays, the call volume, and `audioProcessing` from `getDiagnostics()`: which echo canceller runs, and how it is tuned. Also in a 1v1 call's Safety menu |
| Two phones in one room echo on the loudspeaker | Each canceller removes only its own speaker's sound. Test in different rooms, or with earphones on one phone |
| A foreground service runs while in a room or call | Android cuts an app's network and microphone within seconds of leaving the screen without one. It is the SDK's own (0.9.22): the app only declares it in the manifest. Its notification has a Leave button |
| Co-hosts send 480p, and phones with little memory send less | A co-host's card is at most half the screen, and every phone decodes every card. Naming a quality switches off the SDK's cap for phones with little memory, so the app applies `deviceClass?.cap` itself |
| `permission_handler` is pinned to 12.0.1 | Version 13 needs compile SDK 37, newer than the Android Gradle Plugin that Flutter 3.47 ships with |
| flutter_webrtc comes from `third_party/flutter_webrtc` | A copy of 1.6.3 whose Android renderer has an alpha channel. Without it, Impeller can show the background through the video on some phones. See [PATCHED.md](third_party/flutter_webrtc/PATCHED.md) |
| Impeller is off in debug builds | Its OpenGL path crashes an emulator with no real GPU. Release builds keep it. Delete the line in `android/app/src/debug/AndroidManifest.xml` to run it on a phone |

## Tests

```bash
flutter analyze
flutter test    # seats, permissions, layouts, the gift queue, and every gift file through the SVGA player
```

The room flows were tested on an Android emulator against the live backend and real VoltKit rooms, with browser-SDK clients as the other people in the room, on
`voltkit_rtc` up to 0.9.16. 0.9.23 passes the checks above, and the app builds and starts on the emulator, but no room has been run on it yet. VoltKit
has not tested `voltkit_rtc` on an iPhone, and neither has this app: the iOS project is set up, but treat it as untested.

## Release builds

Copy [`android/key.properties.example`](android/key.properties.example) to `android/key.properties` and fill in your keystore. Without one the release build
is left unsigned, so a debug key never reaches users.

```bash
flutter build apk --release
```

## Credits

MIT, see [LICENSE](LICENSE). The VoltKit name and logo are not part of that licence. Outfit is under the SIL Open Font License, Ionicons under
MIT, and the copy of flutter_webrtc under its own MIT licence.
