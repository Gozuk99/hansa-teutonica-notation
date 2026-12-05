import 'dart:convert';
import 'dart:io';

import 'package:htn/htn.dart';
import 'package:test/test.dart';

Map<String, Object?> schema() =>
    jsonDecode(File('boards/schema.json').readAsStringSync())
        as Map<String, Object?>;

Map<String, Object?> load(String id) =>
    jsonDecode(File('boards/$id.json').readAsStringSync())
        as Map<String, Object?>;

void main() {
  final registry = BoardRegistry.load('boards');

  test('all five published boards load and validate', () {
    expect(registry.boards.keys.toSet(),
        {'HT-BASE-3', 'HT-BASE-45', 'HT-EAST', 'HT-BRIT-3', 'HT-BRIT-45'});
  });

  test('known counts', () {
    expect(registry['HT-BASE-3']!.cities.length, 27);
    expect(registry['HT-BASE-3']!.routes.length, 32);
    expect(registry['HT-EAST']!.hasPermanentMarkers, isTrue);
    expect(registry['HT-BASE-45']!.hasPermanentMarkers, isFalse);
    expect(registry['HT-BRIT-45']!.endCities, 8);
  });

  test('route ids are alphabetical pairs', () {
    for (final b in registry.boards.values) {
      for (final r in b.routes.values) {
        expect(r.a.compareTo(r.b) < 0, isTrue, reason: '${b.id} ${r.id}');
      }
    }
  });

  test('schema rejects an unknown property', () {
    final j = load('HT-BASE-3')..['bogus'] = 1;
    expect(() => Board.fromJson(j, schema()), throwsFormatException);
  });

  test('schema rejects a missing required property', () {
    final j = load('HT-BASE-3')..remove('routes');
    expect(() => Board.fromJson(j, schema()), throwsFormatException);
  });

  test('schema rejects a bad city code', () {
    final j = load('HT-BASE-3');
    ((j['cities'] as List).first as Map)['code'] = 'abc';
    expect(() => Board.fromJson(j, schema()), throwsFormatException);
  });

  test('semantic check: route to an unknown city', () {
    final j = load('HT-BASE-3');
    ((j['routes'] as List).first as Map)['b'] = 'ZZZ';
    expect(() => Board.fromJson(j, schema()), throwsFormatException);
  });

  test('semantic check: merchantOnly space out of range', () {
    final j = jsonDecode(jsonEncode(load('HT-EAST'))) as Map<String, Object?>;
    final r = (j['routes'] as List)
        .cast<Map>()
        .firstWhere((r) => r['merchantOnly'] != null);
    r['merchantOnly'] = [9];
    expect(() => Board.fromJson(j, schema()), throwsFormatException);
  });

  test('mini schema validator basics', () {
    final s = {
      'type': 'object',
      'required': ['a'],
      'additionalProperties': false,
      'properties': {
        'a': {'type': 'integer', 'minimum': 2},
        'b': {
          'enum': ['x', 'y']
        },
      },
    };
    expect(validateJsonSchema({'a': 2, 'b': 'x'}, s), isEmpty);
    expect(validateJsonSchema({'a': 1}, s), isNotEmpty);
    expect(validateJsonSchema({'a': 2, 'b': 'z'}, s), isNotEmpty);
    expect(validateJsonSchema({'a': 2, 'c': 1}, s), isNotEmpty);
    expect(validateJsonSchema({}, s), isNotEmpty);
  });
}
