import 'package:voltkit_rtc/voltkit_rtc.dart' show VideoQuality;

/// The camera quality to ask for. Naming none would send the highest the project allows (1080p), and naming one switches
/// off the SDK's own cap for phones with little memory, so the cap goes in here: [cap] is `client.deviceClass?.cap`.
VideoQuality withinPhone(VideoQuality wanted, VideoQuality? cap) => cap != null && cap.height < wanted.height ? cap : wanted;

/// In a video room a co-host's card is at most half the screen wide, where 480p fills it, and every phone in the room
/// decodes every card. A host gets 720p until the room has more than six cards.
VideoQuality roomQuality({required bool isHost, required int seats, VideoQuality? cap}) =>
    withinPhone(isHost && seats <= 6 ? VideoQuality.p720 : VideoQuality.p480, cap);
