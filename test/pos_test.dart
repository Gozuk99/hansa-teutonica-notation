import 'package:htn/htn.dart';
import 'package:test/test.dart';

const sample =
    'HT-BASE-3@1 - 59:3 a1+0p0w0s0 - - DOR-DUI=2t2t,GOS-QUE=3t3t3t3t,GOT-QUE=3t.2t,HAL-QUE=1t,PAD-WAR=2t2t '
    'ARN=3t,DUI=3t,EMD=3m,GOS=2t,HAL=3t,HAM=1t,HIL=3t,LUB=1t,MAG=2m,MIN=2t,OSN=1t3t,PAD=3t,PER=1t 2:1 - '
    '1:9t0m:32111:3:0;2:2t0m:31111:4:0;3:0t1m:41112:10:0 1=M3g;2=-;3=EXg* '
    'BRE-OSN=APg,HAL-QUE=A3s,HAM-LUB=DVs A31,A42,AP3,DV1,EX2,M31 -|1=-;2=-;3=- - p';

void main() {
  test('sample position round-trips byte for byte', () {
    final p = Position.decode(sample);
    expect(p.encode(), sample);
  });

  test('decoded fields', () {
    final p = Position.decode(sample);
    expect(p.board, 'HT-BASE-3');
    expect(p.seat, 3);
    expect(p.turn, 59);
    expect(p.spaces['DOR-DUI.2'], const PosPiece(2, 't'));
    expect(p.offices['EMD#1'], const PosPiece(3, 'm'));
    expect(p.players.length, 3);
    expect(p.held[3]!.single.used, isTrue);
    expect(p.prestige, {2: 1});
    expect(p.over, isFalse);
  });

  test('wrong field count', () {
    expect(
        () => Position.decode('HT-BASE-3@1 -'), throwsA(isA<PosException>()));
  });

  test('bad turn field names its field', () {
    final bad = sample.replaceFirst(' 59:3 ', ' x:3 ');
    try {
      Position.decode(bad);
      fail('expected error');
    } on PosException catch (e) {
      expect(e.field, 3);
    }
  });

  test('bad pending marker rejected', () {
    final bad = sample.replaceFirst(' - - ', ' Z9 1:EX ');
    expect(() => Position.decode(bad), throwsA(isA<PosException>()));
  });

  final registry = BoardRegistry.load('boards');

  test('the sample is a valid position on its board', () {
    expect(validatePosition(Position.decode(sample), registry), isEmpty);
  });

  test('decode rejects a non-alphabetical route id', () {
    final bad = sample.replaceFirst('DOR-DUI=', 'DUI-DOR=');
    expect(() => Position.decode(bad), throwsA(isA<PosException>()));
    final bad2 = sample.replaceFirst('HAM-LUB=DVs', 'LUB-HAM=DVs');
    expect(() => Position.decode(bad2), throwsA(isA<PosException>()));
  });

  test('validatePosition rejects ids that are not on the board', () {
    List<String> errs(String t) => [
          for (final d in validatePosition(Position.decode(t), registry))
            d.message
        ];
    expect(errs(sample.replaceFirst('DOR-DUI=', 'AAA-BBB=')),
        contains(contains('unknown route')));
    expect(errs(sample.replaceFirst('DOR-DUI=2t2t', 'DOR-DUI=2t2t2t2t2t')),
        contains(contains('only')));
    expect(errs(sample.replaceFirst('ARN=3t', 'ZZZ=3t')),
        contains(contains('unknown city')));
    expect(errs(sample.replaceFirst('EMD=3m', 'EMD=3m3m3m3m3m3m')),
        contains(contains('offices')));
    expect(errs(sample.replaceFirst('HT-BASE-3@1', 'HT-NOPE@1')),
        contains(contains('unknown board')));
  }, skip: false);

  test('game over uses seat 0', () {
    final over = sample
        .replaceFirst(' 59:3 ', ' 70:0 ')
        .replaceAll(RegExp(r' p$'), ' o');
    final p = Position.decode(over);
    expect(p.over, isTrue);
    expect(p.encode(), over);
  });
}
