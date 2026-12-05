import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/id_catalog.dart';

/// Formats shipped with the app (offline): `assets/id_photo/catalog.json`.
final idCatalogProvider = FutureProvider<IdCatalog>((ref) async {
  final json = await rootBundle.loadString('assets/id_photo/catalog.json');
  return IdCatalog.fromJson(jsonDecode(json) as Map<String, dynamic>);
});
