import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show StatsReport;
import 'package:messenger/call_audio_diagnostics.dart';

StatsReport report(String type, Map<String, dynamic> values) => StatsReport(values['id'] as String, type, 1.0, values);

const inbound = {
  'id': 'I1',
  'kind': 'audio',
  'trackIdentifier': 'a1b2c3d4-5e6f-7089-90ab-cdef12345678',
  'ssrc': 1234,
  'bytesReceived': 24000,
  'packetsReceived': 240,
  'packetsLost': 2,
  'jitter': 0.0042,
  'audioLevel': 0.21,
  'totalAudioEnergy': 12.34,
  'totalSamplesReceived': 115200,
  'decoderImplementation': 'Opus',
  'concealedSamples': 960,
  'concealmentEvents': 2,
};

const outbound = {
  'id': 'O1',
  'kind': 'audio',
  'trackIdentifier': 'b1b2c3d4-5e6f-7089-90ab-cdef12345678',
  'ssrc': 5678,
  'bytesSent': 12000,
  'packetsSent': 120,
  'audioLevel': 0.5,
  'totalAudioEnergy': 3.0,
  'totalSamplesSent': 57600,
  'encoderImplementation': 'opus',
  'remoteId': 'R1',
};

void main() {
  group('CallAudioDiagnostics.nextDelay', () {
    test('samples land on seconds 1, 3, 6, 10, then every 15 up to two minutes and every 30 after', () {
      expect(CallAudioDiagnostics.nextDelay(const Duration(seconds: 0)), const Duration(seconds: 1));
      expect(CallAudioDiagnostics.nextDelay(const Duration(seconds: 1)), const Duration(seconds: 2));
      expect(CallAudioDiagnostics.nextDelay(const Duration(seconds: 3)), const Duration(seconds: 3));
      expect(CallAudioDiagnostics.nextDelay(const Duration(seconds: 6)), const Duration(seconds: 4));
      expect(CallAudioDiagnostics.nextDelay(const Duration(seconds: 10)), const Duration(seconds: 15));
      expect(CallAudioDiagnostics.nextDelay(const Duration(seconds: 119)), const Duration(seconds: 15));
      expect(CallAudioDiagnostics.nextDelay(const Duration(seconds: 120)), const Duration(seconds: 30));
      expect(CallAudioDiagnostics.nextDelay(const Duration(minutes: 30)), const Duration(seconds: 30));
    });
  });

  group('CallAudioDiagnostics.formatInbound', () {
    test('first sample prints totals without deltas', () {
      final line = CallAudioDiagnostics.formatInbound(report('inbound-rtp', inbound), null);
      expect(
        line,
        'track=a1b2c3d4 ssrc=1234 bytes=24000 pkts=240 lost=2 samples=115200 jit=4.2ms lvl=0.21 energy=12.3 dec=Opus concealed=960',
      );
    });

    test('next samples add deltas', () {
      final next = report('inbound-rtp', {...inbound, 'bytesReceived': 36000, 'packetsReceived': 360, 'totalSamplesReceived': 172800});
      final line = CallAudioDiagnostics.formatInbound(next, report('inbound-rtp', inbound));
      expect(line, contains('bytes=36000(+12000) pkts=360(+120) lost=2(+0) samples=172800(+57600)'));
      // Редкие поля с нулём не пишем.
      expect(line, isNot(contains('nack=')));
    });

    test('a counter that went down is reported as reset (reconnect recreated the stream)', () {
      final next = report('inbound-rtp', {...inbound, 'bytesReceived': 100});
      expect(CallAudioDiagnostics.formatInbound(next, report('inbound-rtp', inbound)), contains('bytes=100(reset)'));
    });

    test('missing fields do not break the line', () {
      final line = CallAudioDiagnostics.formatInbound(report('inbound-rtp', {'id': 'I2', 'kind': 'audio'}), null);
      expect(line, 'track= ssrc=0 bytes=? pkts=? lost=? samples=?');
    });
  });

  group('CallAudioDiagnostics.formatOutbound', () {
    test('with the paired remote-inbound report appends how the SFU sees the stream', () {
      final remote = report('remote-inbound-rtp', {'id': 'R1', 'packetsLost': 0, 'jitter': 0.0021, 'roundTripTime': 0.045});
      final line = CallAudioDiagnostics.formatOutbound(report('outbound-rtp', outbound), remote, null);
      expect(
        line,
        'track=b1b2c3d4 ssrc=5678 bytes=12000 pkts=120 samples=57600 lvl=0.50 energy=3.0 enc=opus | sfu lost=0 jit=2.1ms rtt=45ms',
      );
    });

    test('without the remote report the line has no suffix', () {
      final line = CallAudioDiagnostics.formatOutbound(report('outbound-rtp', outbound), null, null);
      expect(line, isNot(contains('sfu')));
    });
  });

  group('CallAudioDiagnostics.formatSession', () {
    test('prints category, mode, options, route and volumes', () {
      final line = CallAudioDiagnostics.formatSession({
        'category': 'AVAudioSessionCategoryPlayAndRecord',
        'mode': 'AVAudioSessionModeVoiceChat',
        'options': ['allowBluetoothHFP', 'allowBluetoothA2DP'],
        'sampleRate': 48000.0,
        'ioBufferMs': 5.33,
        'inputChannels': 1,
        'outputChannels': 1,
        'inputAvailable': true,
        'inputGain': 0.75,
        'otherAudioPlaying': false,
        'outputVolume': 0.625,
        'inputs': ['MicrophoneBuiltIn:iPhone Microphone'],
        'outputs': ['Receiver:Receiver'],
      });
      expect(
        line,
        'cat=AVAudioSessionCategoryPlayAndRecord mode=AVAudioSessionModeVoiceChat opts=[allowBluetoothHFP,allowBluetoothA2DP] '
        'sr=48000 1in/1out buf=5.3ms gain=0.75 vol=0.63 input=on otherAudio=no in=[MicrophoneBuiltIn:iPhone Microphone] out=[Receiver:Receiver]',
      );
    });

    test('long device names are cut and missing numbers are marked', () {
      final line = CallAudioDiagnostics.formatSession({
        'outputs': ['BluetoothA2DP:Headphones of ${'x' * 60}'],
        'options': <String>[],
      });
      expect(line, contains('opts=[]'));
      expect(line, contains('sr=?'));
      expect(line, contains('0in/0out'));
      // 40 символов: «BluetoothA2DP:Headphones of » (28) + 12 иксов.
      expect(line, contains('BluetoothA2DP:Headphones of ${'x' * 12}…'));
    });
  });

  group('CallAudioDiagnostics.formatWindowsSession', () {
    test('communication output, volumes and the device list', () {
      final line = CallAudioDiagnostics.formatWindowsSession({
        'output': 'Speakers (Realtek(R) Audio)',
        'consoleOutput': 'Speakers (Realtek(R) Audio)',
        'volume': 0.625,
        'muted': false,
        'appVolume': 1.0,
        'appMuted': false,
        'outputs': ['Headset (Jabra Link 380)', 'Speakers (Realtek(R) Audio)'],
      });
      // media= не пишется: общесистемное устройство то же.
      expect(
        line,
        'out=Speakers (Realtek(R) Audio) vol=0.63 mute=off app=1.00 appMute=off '
        'outputs=[Headset (Jabra Link 380), Speakers (Realtek(R) Audio)]',
      );
    });

    test('a different media output is printed after the communication one', () {
      final line = CallAudioDiagnostics.formatWindowsSession({
        'output': 'Headset (Jabra Link 380)',
        'consoleOutput': 'Speakers (Realtek(R) Audio)',
      });
      expect(line, startsWith('out=Headset (Jabra Link 380) media=Speakers (Realtek(R) Audio) '));
    });

    test('values the runner could not read are marked, not reported as off', () {
      final line = CallAudioDiagnostics.formatWindowsSession({'output': ''});
      expect(line, 'out=? vol=? mute=? app=? appMute=? outputs=[]');
    });

    test('a muted app in the mixer is distinguishable from a muted device', () {
      final line = CallAudioDiagnostics.formatWindowsSession({
        'output': 'Speakers',
        'volume': 0.8,
        'muted': false,
        'appVolume': 0.8,
        'appMuted': true,
      });
      expect(line, 'out=Speakers vol=0.80 mute=off app=0.80 appMute=on outputs=[]');
    });

    test('why the last file did not play is printed only when there was an error', () {
      const state = {'output': 'Speakers', 'lastError': 'IMFCreateSourceReaderFromURL failed (0xC00D36C4)'};
      expect(
        CallAudioDiagnostics.formatWindowsSession(state),
        'out=Speakers vol=? mute=? app=? appMute=? outputs=[] last=IMFCreateSourceReaderFromURL failed (0xC00D36C4)',
      );
      expect(
        CallAudioDiagnostics.formatWindowsSession({...state, 'lastError': ''}),
        'out=Speakers vol=? mute=? app=? appMute=? outputs=[]',
      );
    });
  });
}
