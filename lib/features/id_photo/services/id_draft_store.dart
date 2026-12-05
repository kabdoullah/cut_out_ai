import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Choices of an unfinished ID photo, to offer "Reprendre" later.
class IdDraft extends Equatable {
  final String countryCode;
  final String? documentId;
  final String? variantId;

  /// The prepared photo in app storage, once one was analyzed.
  final String? photoPath;

  const IdDraft({
    required this.countryCode,
    this.documentId,
    this.variantId,
    this.photoPath,
  });

  factory IdDraft.fromJson(Map<String, dynamic> json) => IdDraft(
    countryCode: json['country'] as String,
    documentId: json['document'] as String?,
    variantId: json['variant'] as String?,
    photoPath: json['photo'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'country': countryCode,
    'document': documentId,
    'variant': variantId,
    'photo': photoPath,
  };

  @override
  List<Object?> get props => [countryCode, documentId, variantId, photoPath];
}

class IdDraftStore {
  static const _key = 'id_photo_draft';

  Future<IdDraft?> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return null;
      return IdDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> save(IdDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(draft.toJson()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

final idDraftStoreProvider = Provider<IdDraftStore>((ref) => IdDraftStore());
