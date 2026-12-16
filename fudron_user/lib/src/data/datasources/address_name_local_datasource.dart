import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The names users give their saved addresses ("Mom's place", "Gym").
class AddressNameLocalDataSource {
  const AddressNameLocalDataSource();

  static const _key = 'address_custom_names_v1';

  Future<Map<String, String>> readAll() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final e in decoded.entries)
          if (e.value is String && (e.value as String).isNotEmpty)
            e.key.toString(): e.value as String,
      };
    } catch (_) {
      return {};
    }
  }

  /// Saves [name] for [addressId]; a null or empty name forgets it.
  Future<void> set(String addressId, String? name) async {
    if (addressId.isEmpty) return;
    try {
      final all = await readAll();
      final trimmed = name?.trim() ?? '';
      if (trimmed.isEmpty) {
        all.remove(addressId);
      } else {
        all[addressId] = trimmed;
      }
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode(all),
      );
    } catch (_) {
      // A name that fails to persist falls back to the type — never an error.
    }
  }
}
