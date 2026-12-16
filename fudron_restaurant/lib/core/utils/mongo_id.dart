/// When the document with this Mongo id was created: an ObjectId carries its
/// creation second in the first 8 hex chars.
DateTime? timeFromMongoId(String id) {
  if (id.length != 24) return null;
  final seconds = int.tryParse(id.substring(0, 8), radix: 16);
  if (seconds == null) return null;
  return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}
