import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/core/utils/phone_launcher.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/features/regular_customers/data/regular_customer_repository.dart';
import 'package:food_user_application/features/regular_customers/domain/regular_customer_model.dart';

class RegularCustomersScreen extends ConsumerStatefulWidget {
  const RegularCustomersScreen({super.key});

  @override
  ConsumerState<RegularCustomersScreen> createState() =>
      _RegularCustomersScreenState();
}

class _RegularCustomersScreenState
    extends ConsumerState<RegularCustomersScreen> {
  final _items = <RegularCustomer>[];
  int _page = 0;
  bool _hasNext = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _refresh() async {
    _items.clear();
    _page = 0;
    _hasNext = true;
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasNext) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final next = await ref
          .read(regularCustomerRepositoryProvider)
          .list(page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(next.items);
        _page = next.page;
        _hasNext = next.hasNextPage;
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = apiErrorMessage(e, 'Could not load regular customers.'),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _call(String phone) => callPhone(context, phone);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Regular Customers'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _refresh, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      // Scrollable so pull-to-refresh still works on an empty list.
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: const [
            SizedBox(height: 80),
            Icon(Icons.people_outline, size: 56, color: AppColors.primary),
            SizedBox(height: 16),
            Text(
              'No regular customers yet this month',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              'A customer shows up here after placing 6 orders with you in the '
              'current calendar month. Cancelled orders do not count, and the '
              'count starts again every month.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + (_hasNext || _error != null ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i < _items.length) return _tile(_items[i]);
          return Center(
            child: _loading
                ? const CircularProgressIndicator()
                : TextButton(
                    onPressed: _loadMore,
                    child: Text(_error ?? 'Load more'),
                  ),
          );
        },
      ),
    );
  }

  Widget _tile(RegularCustomer c) {
    final last = c.lastOrderAt;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primaryTint,
              backgroundImage: c.profileImage.isNotEmpty
                  ? NetworkImage(c.profileImage)
                  : null,
              child: c.profileImage.isEmpty
                  ? const Icon(Icons.person, color: AppColors.primary)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name.isEmpty ? 'Customer' : c.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (c.phone.isNotEmpty) Text(c.phone),
                  const SizedBox(height: 4),
                  Text(
                    '${c.monthlyOrderCount} orders this month',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (last != null)
                    Text(
                      'Last order: ${DateFormat('d MMM, h:mm a').format(last)}',
                    ),
                ],
              ),
            ),
            if (c.phone.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.call, color: AppColors.primary),
                onPressed: () => _call(c.phone),
              ),
          ],
        ),
      ),
    );
  }
}
