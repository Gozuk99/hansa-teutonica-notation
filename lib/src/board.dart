import 'dart:convert';
import 'dart:io';

import 'schema.dart';

/// One office (trading-post slot) of a city.
class Office {
  final String piece; // 't' | 'm'
  final int privilege;
  final int vp;
  const Office(this.piece, this.privilege, this.vp);
}

class City {
  final String code;
  final String name;
  final List<Office> offices;
  final bool green;
  final bool prestige;
  final String? country;
  const City(this.code, this.name, this.offices, this.green, this.prestige,
      this.country);
}

class Route {
  final String id;
  final String a;
  final String b;
  final int spaces;
  final Set<int> merchantOnly;
  final String? country;
  final String? permanentMarker;
  const Route(this.id, this.a, this.b, this.spaces, this.merchantOnly,
      this.country, this.permanentMarker);
}

/// A versioned board definition (see `boards/schema.json`).
class Board {
  final String id;
  final int version;
  final String name;
  final List<int> playerCounts;
  final Map<String, City> cities;
  final Map<String, Route> routes;
  final Map<String, List<int>> tracks;
  final Map<String, String> upgradeTiles; // ability -> city (first)
  final List<(String ability, String city)> upgradeList;
  final String prestigeCity;
  final List<int> prestigeLevels;
  final int endCities;
  final List<String> startMarkerRoutes;
  final Map<String, List<String>> countryPermission;
  final Map<String, Object?> raw;

  Board._(
      this.id,
      this.version,
      this.name,
      this.playerCounts,
      this.cities,
      this.routes,
      this.tracks,
      this.upgradeTiles,
      this.upgradeList,
      this.prestigeCity,
      this.prestigeLevels,
      this.endCities,
      this.startMarkerRoutes,
      this.countryPermission,
      this.raw);

  bool get hasPermanentMarkers =>
      routes.values.any((r) => r.permanentMarker != null);

  /// Parses and fully validates [json] against [schema]; throws
  /// [FormatException] listing every problem.
  factory Board.fromJson(
      Map<String, Object?> json, Map<String, Object?> schema) {
    final problems = validateJsonSchema(json, schema);
    if (problems.isNotEmpty) {
      throw FormatException('board schema errors:\n  ${problems.join('\n  ')}');
    }
    final cities = <String, City>{};
    for (final c in (json['cities'] as List).cast<Map<String, Object?>>()) {
      final flags = ((c['flags'] as List?) ?? const []).cast<String>();
      cities[c['code'] as String] = City(
        c['code'] as String,
        c['name'] as String,
        [
          for (final o in (c['offices'] as List).cast<Map<String, Object?>>())
            Office(o['piece'] as String, o['privilege'] as int,
                (o['vp'] as int?) ?? 0)
        ],
        flags.contains('green'),
        flags.contains('prestige'),
        c['country'] as String?,
      );
    }
    final routes = <String, Route>{};
    for (final r in (json['routes'] as List).cast<Map<String, Object?>>()) {
      routes[r['id'] as String] = Route(
        r['id'] as String,
        r['a'] as String,
        r['b'] as String,
        r['spaces'] as int,
        ((r['merchantOnly'] as List?) ?? const []).cast<int>().toSet(),
        r['country'] as String?,
        r['permanentMarker'] as String?,
      );
    }
    final tracks = {
      for (final t
          in (json['abilityTracks'] as List).cast<Map<String, Object?>>())
        t['ability'] as String: (t['levels'] as List).cast<int>()
    };
    final ups = [
      for (final u
          in (json['upgradeTiles'] as List).cast<Map<String, Object?>>())
        (u['ability'] as String, u['city'] as String)
    ];
    final pr = json['prestige'] as Map<String, Object?>;
    final board = Board._(
      json['id'] as String,
      json['version'] as int,
      json['name'] as String,
      (json['playerCounts'] as List).cast<int>(),
      cities,
      routes,
      tracks,
      {for (final u in ups) u.$1: u.$2},
      ups,
      pr['city'] as String,
      [
        for (final l in (pr['levels'] as List).cast<Map<String, Object?>>())
          l['level'] as int
      ],
      json['endCities'] as int,
      (json['startMarkerRoutes'] as List).cast<String>(),
      {
        for (final e
            in ((json['countryPermission'] as Map?) ?? const {}).entries)
          e.key as String: (e.value as List).cast<String>()
      },
      json,
    );
    final sem = board.semanticErrors();
    if (sem.isNotEmpty) {
      throw FormatException('board semantic errors:\n  ${sem.join('\n  ')}');
    }
    return board;
  }

  /// Checks that go beyond the schema: referential integrity and canonical
  /// naming.
  List<String> semanticErrors() {
    final e = <String>[];
    for (final r in routes.values) {
      if (!cities.containsKey(r.a)) e.add('route ${r.id}: unknown city ${r.a}');
      if (!cities.containsKey(r.b)) e.add('route ${r.id}: unknown city ${r.b}');
      if (r.id != '${r.a}-${r.b}')
        e.add('route ${r.id}: id must be "${r.a}-${r.b}"');
      if (r.a.compareTo(r.b) >= 0)
        e.add('route ${r.id}: city codes must be in alphabetical order');
      for (final s in r.merchantOnly) {
        if (s > r.spaces)
          e.add('route ${r.id}: merchantOnly space $s out of range');
      }
    }
    for (final c in prestigeAndRefs()) {
      if (!cities.containsKey(c)) e.add('reference to unknown city $c');
    }
    for (final r in startMarkerRoutes) {
      if (!routes.containsKey(r)) e.add('startMarkerRoutes: unknown route $r');
    }
    for (final c in countryPermission.keys) {
      if (!cities.containsKey(c)) e.add('countryPermission: unknown city $c');
    }
    if (cities[prestigeCity]?.prestige != true) {
      e.add('prestige city $prestigeCity lacks the "prestige" flag');
    }
    final west = (raw['eastWest'] as Map)['west'],
        east = (raw['eastWest'] as Map)['east'];
    if (!cities.containsKey(west) || !cities.containsKey(east)) {
      e.add('eastWest: unknown city');
    }
    return e;
  }

  Iterable<String> prestigeAndRefs() sync* {
    for (final u in upgradeList) {
      yield u.$2;
    }
    yield prestigeCity;
  }

  /// Number of spaces on [routeId], or `null` if the route does not exist.
  int? spacesOf(String routeId) => routes[routeId]?.spaces;

  /// `HAM#1`-style office address validity (1-based office index).
  bool hasOffice(String city, int index) {
    final c = cities[city];
    return c != null && index >= 1 && index <= c.offices.length;
  }
}

/// Loads boards from a directory of `HT-*.json` files plus `schema.json`.
class BoardRegistry {
  final Map<String, Board> boards;
  BoardRegistry._(this.boards);

  /// Loads and validates every board in [dir] (default `boards`).
  factory BoardRegistry.load(String dir) {
    final schemaFile = File('$dir/schema.json');
    final schema =
        jsonDecode(schemaFile.readAsStringSync()) as Map<String, Object?>;
    final out = <String, Board>{};
    final files = Directory(dir)
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'HT-[^/]*\.json$').hasMatch(f.path))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in files) {
      final json = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
      try {
        final b = Board.fromJson(json, schema);
        out[b.id] = b;
      } on FormatException catch (e) {
        throw FormatException('${f.path}: ${e.message}');
      }
    }
    return BoardRegistry._(out);
  }

  Board? operator [](String id) => boards[id];
}
