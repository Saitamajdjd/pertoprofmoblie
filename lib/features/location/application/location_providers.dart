import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/brazil_locations.dart';

const municipalitiesAsset = 'assets/data/municipios_ibge.json';

/// Base local de municípios (~85 KB). Sem retry automático por ser asset local.
final brazilLocationsProvider = FutureProvider<BrazilLocations>(
  retry: (_, _) => null,
  (ref) async {
    final bytes = await rootBundle.load(municipalitiesAsset);
    final json = jsonDecode(
      utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      ),
    );
    return BrazilLocations.fromJson(json as Map<String, dynamic>);
  },
);
