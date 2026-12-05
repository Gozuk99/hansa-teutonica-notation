/// A small JSON Schema validator covering the subset of keywords used by
/// `boards/schema.json`: `type`, `enum`, `pattern`, `minLength`, `minimum`,
/// `maximum`, `required`, `properties`, `additionalProperties`
/// (boolean or schema), `propertyNames`, `items`, `minItems`, `maxItems`,
/// `uniqueItems` and local `$ref` (`#/$defs/...`). Unknown keywords are
/// ignored.
List<String> validateJsonSchema(Object? doc, Map<String, Object?> schema) {
  final errors = <String>[];
  void walk(Object? v, Map<String, Object?> s, String path) {
    final ref = s[r'$ref'];
    if (ref is String) {
      final target = _resolve(schema, ref);
      if (target == null) {
        errors.add('$path: unresolvable \$ref $ref');
        return;
      }
      walk(v, target, path);
      return;
    }
    final type = s['type'];
    if (type is String && !_isType(v, type)) {
      errors.add('$path: expected $type, got ${_describe(v)}');
      return;
    }
    final en = s['enum'];
    if (en is List && !en.contains(v)) {
      errors.add('$path: ${_describe(v)} is not one of ${en.join(', ')}');
    }
    if (v is String) {
      final pat = s['pattern'];
      if (pat is String && !RegExp(pat).hasMatch(v)) {
        errors.add('$path: "$v" does not match /$pat/');
      }
      final ml = s['minLength'];
      if (ml is int && v.length < ml) errors.add('$path: shorter than $ml');
    }
    if (v is num) {
      final mn = s['minimum'], mx = s['maximum'];
      if (mn is num && v < mn) errors.add('$path: $v < minimum $mn');
      if (mx is num && v > mx) errors.add('$path: $v > maximum $mx');
    }
    if (v is List) {
      final mn = s['minItems'], mx = s['maxItems'];
      if (mn is int && v.length < mn) errors.add('$path: fewer than $mn items');
      if (mx is int && v.length > mx) errors.add('$path: more than $mx items');
      if (s['uniqueItems'] == true && v.toSet().length != v.length) {
        errors.add('$path: items are not unique');
      }
      final it = s['items'];
      if (it is Map<String, Object?>) {
        for (var i = 0; i < v.length; i++) {
          walk(v[i], it, '$path[$i]');
        }
      }
    }
    if (v is Map) {
      final req = s['required'];
      if (req is List) {
        for (final k in req) {
          if (!v.containsKey(k)) errors.add('$path: missing required "$k"');
        }
      }
      final props =
          (s['properties'] as Map?)?.cast<String, Object?>() ?? const {};
      final ap = s['additionalProperties'];
      final pn = s['propertyNames'];
      for (final e in v.entries) {
        final k = e.key as String;
        if (pn is Map<String, Object?>) walk(k, pn, '$path/<key $k>');
        final ps = props[k];
        if (ps is Map<String, Object?>) {
          walk(e.value, ps, '$path/$k');
        } else if (ap == false) {
          errors.add('$path: unexpected property "$k"');
        } else if (ap is Map<String, Object?>) {
          walk(e.value, ap, '$path/$k');
        }
      }
    }
  }

  walk(doc, schema, '');
  return errors;
}

Map<String, Object?>? _resolve(Map<String, Object?> root, String ref) {
  if (!ref.startsWith('#/')) return null;
  Object? cur = root;
  for (final part in ref.substring(2).split('/')) {
    if (cur is Map && cur.containsKey(part)) {
      cur = cur[part];
    } else {
      return null;
    }
  }
  return cur is Map<String, Object?> ? cur : null;
}

bool _isType(Object? v, String t) => switch (t) {
      'object' => v is Map,
      'array' => v is List,
      'string' => v is String,
      'integer' => v is int || (v is double && v == v.truncate()),
      'number' => v is num,
      'boolean' => v is bool,
      'null' => v == null,
      _ => true,
    };

String _describe(Object? v) => v == null
    ? 'null'
    : v is Map
        ? 'object'
        : v is List
            ? 'array'
            : '${v.runtimeType} $v';
