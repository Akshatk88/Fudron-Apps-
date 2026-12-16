import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/utils/coalesced_task.dart';
import 'package:food_user_application/features/orders/data/order_repository.dart';

/// Order history, loaded a page at a time: only the newest 20 orders were ever
/// reachable before, however long the history.
class OrderHistoryController extends AsyncNotifier<OrderListPage> {
  String _search = '';

  /// The last page loaded into the list.
  int _page = 1;
  bool _loadingMore = false;
  bool _loadMoreFailed = false;

  @override
  Future<OrderListPage> build() {
    ++_requestId;
    _page = 1;
    _loadingMore = false;
    _loadMoreFailed = false;
    return ref.read(orderRepositoryProvider).list(search: _search);
  }

  /// Bumped per request so a slower, older search can't overwrite the results
  /// of a newer one that finished first.
  int _requestId = 0;

  /// More (older) pages exist on the server.
  bool get hasMore => (state.value?.totalPages ?? 1) > _page;

  /// The last [loadMore] failed; the list offers a retry instead of spinning.
  bool get loadMoreFailed => _loadMoreFailed;

  /// A search is applied.
  bool get isSearching => _search.isNotEmpty;

  /// Appends the next page.
  Future<void> loadMore() async {
    if (_loadingMore || !hasMore || state.value == null) return;
    _loadingMore = true;
    _loadMoreFailed = false;
    final requestId = _requestId;
    final nextPage = _page + 1;
    try {
      final next = await ref
          .read(orderRepositoryProvider)
          .list(page: nextPage, search: _search);
      final current = state.value;
      if (requestId != _requestId || !ref.mounted || current == null) return;
      _page = nextPage;
      state = AsyncValue.data(
        OrderListPage(
          // New orders push older ones onto the next page, so the same order
          // can come back twice.
          orders: dedupeById([...current.orders, ...next.orders], (o) => o.id),
          total: next.total,
          totalPages: next.totalPages,
        ),
      );
    } catch (_) {
      final current = state.value;
      if (requestId != _requestId || !ref.mounted || current == null) return;
      _loadMoreFailed = true;
      // Same orders, new object: rebuilds the list to show the retry.
      state = AsyncValue.data(
        OrderListPage(
          orders: current.orders,
          total: current.total,
          totalPages: current.totalPages,
        ),
      );
    } finally {
      if (requestId == _requestId) _loadingMore = false;
    }
  }

  Future<void> refresh() async {
    final requestId = ++_requestId;
    _page = 1;
    _loadingMore = false;
    _loadMoreFailed = false;
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(
      () => ref.read(orderRepositoryProvider).list(search: _search),
    );
    if (requestId == _requestId && ref.mounted) state = next;
  }

  Future<void> search(String query) async {
    _search = query;
    await refresh();
  }
}

final orderHistoryControllerProvider =
    AsyncNotifierProvider<OrderHistoryController, OrderListPage>(
      OrderHistoryController.new,
    );
