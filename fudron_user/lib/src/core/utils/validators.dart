import 'localizations.dart';

/// Shared input rules.
class Validators {
  Validators._();

  /// Deliberately loose on the local part — one @, no spaces — but the TLD has
  /// to be at least two letters, so `a@b.c` and `a@b.1` are rejected.
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[a-zA-Z]{2,}$');

  /// Mail domains typed often enough that a near-miss is a typo rather than a
  /// real address.
  static const List<String> _knownDomains = [
    'gmail.com',
    'googlemail.com',
    'yahoo.com',
    'yahoo.co.in',
    'yahoo.in',
    'ymail.com',
    'hotmail.com',
    'hotmail.co.uk',
    'outlook.com',
    'outlook.in',
    'live.com',
    'msn.com',
    'icloud.com',
    'me.com',
    'mac.com',
    'aol.com',
    'rediffmail.com',
    'protonmail.com',
    'proton.me',
    'zoho.com',
    'zohomail.in',
    'email.com',
    'mail.com',
    'gmx.com',
    'yandex.com',
    'fastmail.com',
    'hey.com',
    'qq.com',
    '163.com',
  ];

  /// TLDs that are only ever a slipped finger on `.com`.
  static const List<String> _badTlds = [
    'con',
    'cmo',
    'vom',
    'xom',
    'comm',
    'ocm',
    'cim',
    'som',
  ];

  /// Returns an error message, or null when [value] is a usable email.
  static String? email(String value) {
    final v = value.trim();
    if (v.isEmpty) return null;
    if (!_email.hasMatch(v)) return appL10n.validationInvalidEmail;

    // A regex only proves the address is well-formed.
    final domain = v.split('@').last.toLowerCase();
    if (_knownDomains.contains(domain)) return null;

    if (_badTlds.contains(domain.split('.').last)) {
      return appL10n.validationDidYouMeanDomain('.com');
    }

    for (final known in _knownDomains) {
      if (_editDistance(domain, known) <= 2) {
        return appL10n.validationDidYouMeanDomain(known);
      }
    }
    return null;
  }

  /// Levenshtein distance, two rows rather than a full matrix.
  static int _editDistance(String a, String b) {
    if (a == b) return 0;
    if ((a.length - b.length).abs() > 2) return 3; // over threshold, stop early
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final curr = List<int>.filled(b.length + 1, 0);
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = [
          curr[j - 1] + 1,
          prev[j] + 1,
          prev[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      prev = curr;
    }
    return prev[b.length];
  }

  /// Indian mobile: 10 digits starting 6-9, ignoring any +91 the user pasted.
  static String? phone(String value) {
    final digits = digitsOf(value);
    final local = digits.length == 12 && digits.startsWith('91')
        ? digits.substring(2)
        : digits;
    if (local.length != 10 || !RegExp(r'^[6-9]').hasMatch(local)) {
      return appL10n.validationInvalidPhone;
    }
    return null;
  }

  /// Indian PIN: exactly 6 digits, never starting with 0.
  static String? pincode(String value) {
    final digits = digitsOf(value);
    if (digits.length != 6 || digits.startsWith('0')) {
      return appL10n.validationInvalidPincode;
    }
    return null;
  }

  /// Letters of any alphabet (with their combining marks) and spaces only.
  static final RegExp _nameChars = RegExp(r'^[\p{L}\p{M} ]+$', unicode: true);

  static String? name(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 2) return appL10n.validationEnterFullName;
    if (!_nameChars.hasMatch(trimmed)) {
      return appL10n.validationNameLettersOnly;
    }
    return null;
  }

  static String digitsOf(String value) => value.replaceAll(RegExp(r'\D'), '');
}
