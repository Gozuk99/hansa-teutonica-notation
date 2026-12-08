import 'package:htn/htn.dart';
import 'package:test/test.dart';

const legacy = '''
[Spec "0.1.0-draft"]
[Board "HT-BASE-3"]
[BoardVersion "1"]
[Players "3"]
[Modules "-"]
[Markers "BRE-OSN=EXg GOS-HIL=APg LUN-PER=M3g"]

1. 1: Pt GOT-QUE.1
''';
const id = 'example:abc123';
const first =
    'sha256:45243200a309826c15a642b96104ea755dfd33102ebd0ea5dcf113dbd6476846';
const next =
    'sha256:5bccc701d3fc7061e2898f79182b8982de8cae351406bde8c6902c69719ac1a5';

void main() {
  final registry = BoardRegistry.load('boards');
  List<String> errors(GameRecord record) => validateRecord(record, registry)
      .where((d) => d.severity == Severity.error)
      .map((d) => d.message)
      .toList();
  final seed = parseRecord(legacy);
  final stamped = stampRecord(seed, gameId: id);
  final exported = writeRecord(stamped);

  test('both supported drafts read and validate without a version warning', () {
    for (final record in [seed, parseRecord(exported)]) {
      expect(record.specVersionWarning, isNull);
      expect(validateRecord(record, registry), isEmpty);
    }
  });

  test('canonical payment order does not mutate the record or the display', () {
    final input = legacy
        .replaceFirst('[Modules "-"]', '[Modules "EF"]\n[Favours "IT DA XA"]')
        .replaceFirst('Pt GOT-QUE.1', 'F IT[M3g,APg]');
    final reversed = parseRecord(input);
    final canonical = parseRecord(input.replaceFirst('M3g,APg', 'APg,M3g'));
    final a = stampRecord(reversed, gameId: id);
    final b = stampRecord(canonical, gameId: id);
    expect(a.header('Checksum'), b.header('Checksum'));
    expect(writeRecord(a), writeRecord(b));
    expect(writeRecord(a), contains('F IT[APg,M3g]'));
    expect(writeRecord(a), contains('[Favours "IT DA XA"]'));
    expect(
        (reversed.turns.single.items.single as Favour).markers, ['M3g', 'APg']);
  });

  test('legacy 0.1 still validates without identity or checksum', () {
    expect(errors(seed), isEmpty);
    expect(writeRecord(seed), legacy);
    final old = parseRecord(
        legacy.replaceFirst('\n\n', '\n[GameId "old"]\n[Checksum "old"]\n\n'));
    expect(errors(old), isEmpty);
    expect(writeRecord(old), contains('[Checksum "old"]\n[GameId "old"]\n\n'));
  });

  test('0.2 requires both headers and checks their syntax', () {
    final bare = parseRecord(legacy.replaceFirst('0.1.0-draft', '0.2.0-draft'));
    expect(
        errors(bare), ['missing [GameId] header', 'missing [Checksum] header']);
    expect(errors(parseRecord(exported.replaceFirst(id, 'bad id'))),
        contains(contains('source:id')));
    expect(errors(parseRecord(exported.replaceFirst(first, 'sha256:short'))),
        contains(contains('64 lowercase hex digits')));
    expect(
        () => stampRecord(seed, gameId: 'noNamespace'), throwsFormatException);
  });

  test('partial and extended exports match the published vectors', () {
    expect(stamped.header('Checksum'), first);
    expect(errors(parseRecord(exported)), isEmpty);
    final later = parseRecord('${exported}2. 2: Pt HAM-LUB.1\n');
    expect(errors(later), contains(contains('does not match')));
    final restamped = stampRecord(later, gameId: id);
    expect(restamped.header('GameId'), stamped.header('GameId'));
    expect(restamped.header('Checksum'), next);
    expect(errors(restamped), isEmpty);
    expect(writeRecord(stampRecord(restamped, gameId: id)),
        writeRecord(restamped));
    expect(() => stampRecord(later, gameId: 'example:other'),
        throwsFormatException);
    expect(seed.header('GameId'), isNull);
  });

  test('canonicalization ignores whitespace, comments, glyphs and CRLF', () {
    final noisy = exported
        .replaceFirst('Pt GOT-QUE.1', 'Pt    GOT-QUE.1!? {drop this}')
        .replaceFirst('BRE-OSN=EXg GOS-HIL=APg LUN-PER=M3g',
            ' LUN-PER=M3g   GOS-HIL=APg BRE-OSN=EXg ')
        .replaceAll('\n', '\r\n');
    final read = parseRecord(noisy);
    expect(recordChecksum(read), first);
    expect(errors(read), isEmpty);
    expect(writeRecord(read), exported);
    expect(writeRecord(read, keepCommentary: true), contains('{drop this}'));
  });

  test('content changes invalidate the digest without silently repairing it',
      () {
    for (final edit in [
      exported.replaceFirst('GOT-QUE.1', 'GOT-QUE.2'),
      exported.replaceFirst(id, 'example:other'),
      exported.replaceFirst('\n\n', '\n[ExportNote "caf\u00e9"]\n\n'),
    ]) {
      final read = parseRecord(edit);
      expect(errors(read), contains(contains('does not match')));
      expect(writeRecord(read), contains('[Checksum "$first"]'));
    }
    expect(stampRecord(seed, gameId: 'example:other').header('Checksum'),
        isNot(first));
  });
}
