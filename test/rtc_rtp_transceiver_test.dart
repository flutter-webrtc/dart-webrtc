@TestOn('browser')
library;

import 'dart:async';

import 'package:dart_webrtc/dart_webrtc.dart';
import 'package:test/test.dart';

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
    expect(audio.transceiverId, isNotEmpty);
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

    expect((await receiver.getTransceivers()).map((t) => t.transceiverId),
        [remote.transceiverId]);
  });
}
