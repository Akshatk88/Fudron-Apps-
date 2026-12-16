import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/datasources/chat_remote_datasource.dart';
import '../data/datasources/chat_thread_local_datasource.dart';
import 'network_providers.dart';

final chatRemoteDataSourceProvider = Provider<ChatRemoteDataSource>((ref) {
  return ChatRemoteDataSource(ref.watch(apiClientProvider));
});

/// Which conversation (restaurant / delivery partner) each of the user's own
/// chat messages went to — one in-memory cache for the app.
final chatThreadLocalDataSourceProvider = Provider<ChatThreadLocalDataSource>(
  (ref) => ChatThreadLocalDataSource(),
);
