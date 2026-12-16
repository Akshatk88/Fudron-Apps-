import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/datasources/address_book_local_datasource.dart';
import '../../../data/datasources/address_name_local_datasource.dart';
import '../../../data/datasources/address_remote_datasource.dart';
import '../../../data/models/address_model.dart';
import '../../../di/address_providers.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

/// Saved addresses, backed by `/food/user/addresses`.
final addressViewModelProvider =
    NotifierProvider<AddressViewModel, List<AddressModel>>(
      AddressViewModel.new,
    );

class AddressViewModel extends Notifier<List<AddressModel>> {
  /// Ids of addresses that exist only in this device's address book.
  static const localPrefix = 'local:';

  AddressRemoteDataSource get _remote =>
      ref.read(addressRemoteDataSourceProvider);

  bool isLoading = false;
  String? error;

  /// Id of the address most recently added or updated by [addAddress].
  String? lastAddedId;

  static const _names = AddressNameLocalDataSource();
  static const _book = AddressBookLocalDataSource();

  /// [a] with the user's own name for it, when they gave one.
  AddressModel _named(AddressModel a, Map<String, String> names) {
    // A name the server returned (title differs from the type) is the real one.
    if (a.title.trim().isNotEmpty && a.title != a.type) return a;
    final name = names[a.id];
    return (name == null || name.isEmpty) ? a : a.copyWith(title: name);
  }

  @override
  List<AddressModel> build() {
    // Reload whenever the session changes.
    ref.listen(authViewModelProvider, (previous, next) {
      if (previous?.value?.id != next.value?.id) {
        if (next.value == null) {
          state = const [];
        } else {
          unawaited(load());
        }
      }
    });

    if (ref.read(authViewModelProvider).value != null) {
      unawaited(load());
    }
    return const [];
  }

  /// Remembers [a] in the device's address book — replacing the entry for the
  /// same place if there is one, so a re-save does not pile up copies.
  List<AddressModel> _upsertInBook(List<AddressModel> book, AddressModel a) {
    final i = book.indexWhere((b) => isSameSavedPlace(b, a));
    final entry = a.copyWith(
      id: i >= 0 ? book[i].id : 'b${DateTime.now().microsecondsSinceEpoch}',
      isDefault: false,
    );
    return i >= 0
        ? [for (var k = 0; k < book.length; k++) k == i ? entry : book[k]]
        : [...book, entry];
  }

  Future<void> load() async {
    isLoading = true;
    error = null;
    try {
      final fetched = await _remote.getAddresses();
      final names = await _names.readAll();
      final server = [for (final a in fetched) _named(a, names)];

      // Remember everything the server has right now, so that if a later save
      // makes it drop one, it is still here to show.
      var book = await _book.readAll();
      for (final s in server) {
        book = _upsertInBook(book, s);
      }
      await _book.writeAll(book);

      final dropped = [
        for (final b in book)
          if (!server.any((s) => isSameSavedPlace(s, b)))
            b.copyWith(id: '$localPrefix${b.id}'),
      ];
      state = [...server, ...dropped];
    } catch (e) {
      error = _messageOf(e);
      _log('load() failed: $e');
    } finally {
      isLoading = false;
    }
  }

  Future<bool> addAddress(AddressModel address) async {
    try {
      final created = await _remote.addAddress(address);

      // "Save address as" — the server may only hold Home / Office / Other as
      // the label, so the name is also kept on the device.
      final custom = address.title.trim();
      final hasCustom = custom.isNotEmpty && custom != address.type;
      await _names.set(created.id, hasCustom ? custom : null);
      final saved = hasCustom ? created.copyWith(title: custom) : created;

      await _book.writeAll(_upsertInBook(await _book.readAll(), saved));

      lastAddedId = saved.id;
      state = state.any((a) => a.id == saved.id)
          ? [for (final a in state) a.id == saved.id ? saved : a]
          : [...state, saved];
      return true;
    } catch (e) {
      error = _messageOf(e);
      _log('addAddress() failed: $e');
      return false;
    }
  }

  Future<bool> editAddress(AddressModel address) async {
    try {
      final updated = await _remote.updateAddress(address);

      final custom = address.title.trim();
      final hasCustom = custom.isNotEmpty && custom != address.type;
      await _names.set(updated.id, hasCustom ? custom : null);
      final saved = hasCustom ? updated.copyWith(title: custom) : updated;

      await _book.writeAll(_upsertInBook(await _book.readAll(), saved));

      state = [for (final a in state) a.id == saved.id ? saved : a];
      return true;
    } catch (e) {
      error = _messageOf(e);
      _log('editAddress() failed: $e');
      return false;
    }
  }

  /// Removes the address from the list at once, then deletes it on the server.
  Future<bool> deleteAddress(String id) async {
    final index = state.indexWhere((a) => a.id == id);
    if (index < 0) return true;
    final target = state[index];
    state = [
      for (final a in state)
        if (a.id != id) a,
    ];

    try {
      // An address only this device has needs no server call.
      if (!id.startsWith(localPrefix)) {
        try {
          await _remote.deleteAddress(id);
        } on NotFoundFailure {
          // Already gone on the server — which is what was asked for.
        }
        await _names.set(id, null);
      }

      // Forget it in the book too, or it would come straight back as a card.
      final book = await _book.readAll();
      await _book.writeAll([
        for (final b in book)
          if (!isSameSavedPlace(b, target)) b,
      ]);
      return true;
    } catch (e) {
      error = _messageOf(e);
      _log('deleteAddress() failed: $e');
      if (!state.any((a) => a.id == id)) {
        final restored = [...state]
          ..insert(index.clamp(0, state.length), target);
        state = restored;
      }
      return false;
    }
  }

  Future<String?> activateLocal(String localId) async {
    if (!localId.startsWith(localPrefix)) return localId;
    try {
      final bookId = localId.substring(localPrefix.length);
      final book = await _book.readAll();
      final entry = book.where((b) => b.id == bookId).firstOrNull;
      if (entry == null) {
        error = appL10n.addressNoLongerAvailable;
        return null;
      }

      final created = await _remote.addAddress(entry);
      final custom = entry.title.trim();
      if (custom.isNotEmpty && custom != entry.type) {
        await _names.set(created.id, custom);
      }
      // Bring the list back in line with what the server now holds.
      await load();
      return created.id;
    } catch (e) {
      error = _messageOf(e);
      _log('activateLocal() failed: $e');
      return null;
    }
  }

  /// Marks the address as default at once, then tells the server; the previous
  /// default comes back if the server refuses.
  Future<bool> setDefaultAddress(String id) async {
    final before = state;
    // The server clears the flag on the previous default, so mirror that
    // locally instead of trusting only the returned row.
    state = [for (final a in state) a.copyWith(isDefault: a.id == id)];
    try {
      var serverId = id;
      if (id.startsWith(localPrefix)) {
        final real = await activateLocal(id);
        if (real == null) {
          state = before;
          return false;
        }
        serverId = real;
      }

      await _remote.setDefault(serverId);
      state = [for (final a in state) a.copyWith(isDefault: a.id == serverId)];
      return true;
    } catch (e) {
      error = _messageOf(e);
      _log('setDefaultAddress() failed: $e');
      state = before;
      return false;
    }
  }

  String _messageOf(Object e) =>
      e is Failure ? e.message : appL10n.commonSomethingWentWrongTryAgain;

  void _log(String msg) {
    if (kDebugMode) developer.log(msg, name: 'Address');
  }

  AddressModel? get defaultAddress {
    for (final a in state) {
      if (a.isDefault) return a;
    }
    return state.isEmpty ? null : state.first;
  }
}
