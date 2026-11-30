import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:automotive_scanner/data/datasources/obd_connection.dart';
import 'package:automotive_scanner/data/datasources/elm327_driver.dart';
import 'package:automotive_scanner/domain/services/adapter_check.dart';

/// Scripted adapter double (replays chosen text; not a real device).
class Fake implements ObdConnection {
  final _c = StreamController<String>.broadcast();
  final String? Function(String) reply;
  int n = 0;
  Fake(this.reply);
  @override Future<bool> connect(String t) async => true;
  @override Future<void> disconnect() async {}
  @override Stream<String> get responseStream => _c.stream;
  @override bool get isConnected => true;
  @override String get connectionType => 'fake';
  @override Future<void> send(String command) async {
    final cmd = command.trim().toUpperCase().replaceAll(' ', '');
    if (cmd.isEmpty) return;
    n++;
    final r = reply(cmd);
    if (r == null) return; // silence
    scheduleMicrotask(() => _c.add('$r\r\r>'));
  }
}

void main() {
  test('silent device: init fails with an explanation (e.g. proprietary dongle)', () async {
    final d = Elm327Driver(connection: Fake((_) => null));
    expect(await d.initialize(), false);
    expect(d.initProblem, contains('proprietary'));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('check: v2.1 string warned, repeat test and VIN reported', () async {
    int k = 0;
    final f = Fake((c) {
      switch (c) {
        case 'ATI': return 'ELM327 v2.1';
        case 'AT@1': return 'OBDII to RS232 Interpreter';
        case 'STI': return '?';
        case 'ATRV': return '12.4V';
        case 'ATDPN': return 'A5';
        case 'ATDP': return 'AUTO, ISO 14230-4 (KWP FAST)';
        case '0100': k++; return k == 4 ? 'NO DATA' : '41 00 BE 3E B8 11';
        case '0902': return 'NO DATA';
      }
      return 'OK';
    });
    final d = Elm327Driver(connection: f);
    await d.connectToEcu();
    final r = await AdapterCheck.run(d);
    final txt = r.toText();
    expect(txt, contains('2.1'));
    expect(txt, contains('Repeat test'));
    expect(r.successRate, lessThan(1.0));
    expect(txt, contains('12.4'));
    expect(txt, contains('no VIN'));
  });

  test('verdict: v2.x string means likely clone; Arabic text available', () async {
    int k = 0;
    final f = Fake((c) {
      switch (c) {
        case 'ATI': return 'ELM327 v2.1';
        case 'AT@1': return '?';
        case 'STI': return '?';
        case 'ATRV': return '12.4V';
        case 'ATDPN': return 'A5';
        case 'ATDP': return 'AUTO, ISO 14230-4 (KWP FAST)';
        case '0100': k++; return k == 4 ? 'NO DATA' : '41 00 BE 3E B8 11';
        case '0902': return 'NO DATA';
      }
      return 'OK';
    });
    final d = Elm327Driver(connection: f);
    await d.connectToEcu();
    final r = await AdapterCheck.run(d);
    expect(r.verdict, AdapterVerdict.likelyClone);
    expect(r.verdictHeadline(false), contains('clone'));
    expect(r.verdictHeadline(true), contains('مقلدة'));
    expect(r.verdictBody(true), contains('K-line'));
    final ar = r.toText(ar: true);
    expect(ar, contains('اختبار التكرار'));
    expect(ar, contains('فولت البطارية'));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('verdict: STN chip answers means no clone signs', () async {
    final f = Fake((c) {
      switch (c) {
        case 'ATI': return 'OBDLink MX+';
        case 'AT@1': return '?';
        case 'STI': return 'STN2120 v4.5.0';
        case 'ATRV': return '12.6V';
        case 'ATDPN': return 'A6';
        case 'ATDP': return 'AUTO, ISO 15765-4 (CAN 11/500)';
        case '0100': return '41 00 BE 3E B8 11';
        case '0902': return 'NO DATA';
      }
      return 'OK';
    });
    final d = Elm327Driver(connection: f);
    await d.connectToEcu();
    final r = await AdapterCheck.run(d);
    expect(r.verdict, AdapterVerdict.likelyGenuine);
    expect(r.verdictBody(false), contains('not proof'));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('verdict: adapter that never identifies itself is unknown', () async {
    final f = Fake((c) {
      switch (c) {
        case '0100': return '41 00 BE 3E B8 11';
        case '0902': return 'NO DATA';
      }
      return '?';
    });
    final d = Elm327Driver(connection: f);
    await d.connectToEcu();
    final r = await AdapterCheck.run(d);
    expect(r.verdict, AdapterVerdict.unknown);
    expect(r.verdictHeadline(true), contains('أحكم'));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('verdict: 0/10 valid replies when ECU connected flags likelyClone not unknown', () async {
    int count = 0;
    final f = Fake((c) {
      switch (c) {
        case 'ATI': return 'ELM327 v1.5';
        case 'AT@1': return 'OBDII to RS232 Interpreter';
        case 'STI': return '?';
        case 'ATRV': return '12.5V';
        case 'ATDPN': return 'A6';
        case 'ATDP': return 'AUTO, ISO 15765-4 (CAN 11/500)';
        case '0100':
          count++;
          // Answer initial connectToEcu() once, then drop all 10 repeat-test calls
          return count == 1 ? '41 00 BE 3E B8 11' : 'NO DATA';
        case '0902': return 'NO DATA';
      }
      return 'OK';
    });
    final d = Elm327Driver(connection: f);
    expect(await d.connectToEcu(), true);
    final r = await AdapterCheck.run(d);
    expect(r.successRate, 0.0);
    expect(r.verdict, AdapterVerdict.likelyClone);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('verdict: genuine STN chip with unstable replies warns of wiring/link drop, not clone', () async {
    int k = 0;
    final f = Fake((c) {
      switch (c) {
        case 'ATI': return 'OBDLink LX';
        case 'AT@1': return 'ScanTool.net';
        case 'STI': return 'STN1151 v4.2.0';
        case 'ATRV': return '12.2V';
        case 'ATDPN': return 'A6';
        case 'ATDP': return 'AUTO, ISO 15765-4 (CAN 11/500)';
        case '0100':
          k++;
          // Initial connect succeeds, then half the repeat test frames drop
          if (k == 1 || k.isEven) return '41 00 BE 3E B8 11';
          return 'NO DATA';
        case '0902': return 'NO DATA';
      }
      return 'OK';
    });
    final d = Elm327Driver(connection: f);
    expect(await d.connectToEcu(), true);
    final r = await AdapterCheck.run(d);
    expect(r.successRate, lessThan(0.8));
    expect(r.verdict, AdapterVerdict.unknown);
    expect(r.toText(), contains('STN1151'));
    expect(r.toText(), contains('STN link instability'));
    expect(r.verdictHeadline(false), isNot(contains('clone')));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('disconnect mid-check returns clean report without throwing', () async {
    var connected = true;
    int calls = 0;
    final c = StreamController<String>.broadcast();
    final conn = _DisconnectableFake(
      isConn: () => connected,
      stream: c.stream,
      onSend: (cmd) {
        calls++;
        if (calls >= 3) {
          connected = false;
          return;
        }
        scheduleMicrotask(() => c.add('ELM327 v1.5\r\r>'));
      },
    );
    final d = Elm327Driver(connection: conn);
    final r = await AdapterCheck.run(d);
    expect(r.verdict, AdapterVerdict.unknown);
    expect(r.hasFail, true);
    expect(r.toText(), contains('disconnected'));
  });

  test('Elm327Driver sendToModule executes header, CRA, command, AR, and SH 7DF atomically without interleaving', () async {
    final order = <String>[];
    final f = Fake((c) {
      order.add(c);
      if (c == 'ATDP') return 'AUTO, ISO 15765-4 (CAN 11/500)';
      if (c == '010C') return '41 0C 0B B8';
      if (c == '22F190') return '62 F1 90 31 48 47 43';
      return 'OK';
    });
    final d = Elm327Driver(connection: f);
    final r1 = d.sendToModule('7E1', '22F190');
    final r2 = d.executeCommand('010C');
    final res = await Future.wait([r1, r2]);
    expect(res[0], contains('62 F1 90'));
    expect(res[1], contains('41 0C 0B B8'));
    final modCmds = order.sublist(0, order.indexOf('010C'));
    expect(modCmds, ['ATSH7E1', 'ATCRA7E9', '22F190', 'ATAR', 'ATSH7DF']);
  });
}

class _DisconnectableFake implements ObdConnection {
  final bool Function() isConn;
  final Stream<String> stream;
  final void Function(String) onSend;
  _DisconnectableFake({required this.isConn, required this.stream, required this.onSend});
  @override Future<bool> connect(String t) async => true;
  @override Future<void> disconnect() async {}
  @override Stream<String> get responseStream => stream;
  @override bool get isConnected => isConn();
  @override String get connectionType => 'fake';
  @override Future<void> send(String command) async => onSend(command);
}
