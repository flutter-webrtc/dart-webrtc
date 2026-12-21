@TestOn('browser')
library;

import 'dart:async';

import 'package:dart_webrtc/dart_webrtc.dart';
import 'package:test/test.dart';

final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  test('a transceiver keeps one id for its whole life', () async {
    final pc = await createPeerConnection({});
    addTearDown(pc.close);
    final audio = await pc.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeAudio,
        init: RTCRtpTransceiverInit(direction: TransceiverDirection.SendOnly));
    final video = await pc.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: RTCRtpTransceiverInit(direction: TransceiverDirection.SendOnly));

    expect(video.mid, isEmpty);
    expect(audio.transceiverId, matches(_uuidV4));
    expect(video.transceiverId, matches(_uuidV4));
    expect(video.transceiverId, isNot(audio.transceiverId));
    expect((await pc.getTransceivers()).map((t) => t.transceiverId),
        [audio.transceiverId, video.transceiverId]);

    await pc.setLocalDescription(await pc.createOffer());

    final after = await pc.getTransceivers();
    expect(after.map((t) => t.mid), everyElement(isNotEmpty));
    expect(after.map((t) => t.transceiverId),
        [audio.transceiverId, video.transceiverId]);
  });

  test('a transceiver from onTrack keeps the id getTransceivers reports',
      () async {
    final sender = await createPeerConnection({});
    final receiver = await createPeerConnection({});
    addTearDown(sender.close);
    addTearDown(receiver.close);
    await sender.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: RTCRtpTransceiverInit(direction: TransceiverDirection.SendOnly));
    final tracked = Completer<RTCTrackEvent>();
    receiver.onTrack = (event) {
      if (!tracked.isCompleted) tracked.complete(event);
    };

    await receiver.setRemoteDescription(await sender.createOffer());
    final remote = (await tracked.future).transceiver!;

    expect(remote.transceiverId, matches(_uuidV4));
    expect((await receiver.getTransceivers()).map((t) => t.transceiverId),
        [remote.transceiverId]);
  });
}
