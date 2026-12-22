@TestOn('browser')
library;

import 'package:dart_webrtc/dart_webrtc.dart';
import 'package:test/test.dart';

void main() {
  test('receiver.parameters can be read after negotiation', () async {
    final caller = await createPeerConnection({});
    final callee = await createPeerConnection({});
    addTearDown(caller.close);
    addTearDown(callee.close);
    await caller.addTransceiver(kind: RTCRtpMediaType.RTCRtpMediaTypeAudio);
    await caller.addTransceiver(kind: RTCRtpMediaType.RTCRtpMediaTypeVideo);

    final offer = await caller.createOffer();
    await caller.setLocalDescription(offer);
    await callee.setRemoteDescription(offer);
    final answer = await callee.createAnswer();
    await callee.setLocalDescription(answer);
    await caller.setRemoteDescription(answer);

    final receivers = await callee.getReceivers();
    expect(receivers, hasLength(2));
    for (final receiver in receivers) {
      final parameters = receiver.parameters;
      expect(parameters.codecs, isNotEmpty);
      expect(parameters.encodings!.map((e) => e.active), everyElement(isTrue));
    }
  });

  test('sender.parameters reports the active flag of each encoding', () async {
    final pc = await createPeerConnection({});
    addTearDown(pc.close);
    final transceiver = await pc.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: RTCRtpTransceiverInit(
            direction: TransceiverDirection.SendOnly,
            sendEncodings: [
              RTCRtpEncoding(rid: 'a', active: false),
              RTCRtpEncoding(rid: 'b', active: true),
            ]));

    expect(transceiver.sender.parameters.encodings!.map((e) => e.active),
        [false, true]);
  });
}
