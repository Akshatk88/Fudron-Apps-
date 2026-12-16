final RegExp _appTagPrefix = RegExp(
  r'^\s*(?:[^\s\w\[\]]{1,3}\s*)?\[(?:user|shop|rider|admin)\]\s*',
  caseSensitive: false,
  unicode: true,
);

/// [title] without a leading app tag.
String stripAppTitlePrefix(String? title) {
  if (title == null) return '';
  return title.replaceFirst(_appTagPrefix, '').trim();
}
