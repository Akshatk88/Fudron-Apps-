import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/features/orders/data/order_chat_repository.dart';
import 'package:food_user_application/features/orders/data/order_repository.dart';
import 'package:food_user_application/features/orders/domain/order_chat_message.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/controllers/order_chat_controller.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/controllers/restaurant_profile_controller.dart';

/// Chat with the customer (and the delivery partner — one shared thread per
/// order) about one order.
class OrderChatScreen extends ConsumerStatefulWidget {
  const OrderChatScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
    this.readOnly = false,
  });

  final String orderId;
  final OrderModel? initialOrder;
  final bool readOnly;

  @override
  ConsumerState<OrderChatScreen> createState() => _OrderChatScreenState();
}

class _OrderChatScreenState extends ConsumerState<OrderChatScreen> {
  late final OrderChatController _chat;
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  /// The order as looked up / fetched; the live orders list wins when it has
  /// the order (it follows status changes).
  OrderModel? _order;
  bool _orderLoading = false;
  Object? _orderError;

  /// Mongo id of the order once known — the socket room and message key.
  String? _orderMongoId;
  bool _chatRegistered = false;

  List<OrderChatMessage> _messages = const [];
  final List<PendingChatMessage> _pending = [];
  final Map<String, Timer> _echoTimers = {};
  int _localSeq = 0;
  StreamSubscription<OrderChatMessage>? _sub;

  bool _historyLoading = false;
  bool _historyUnavailable = false;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _chat = ref.read(orderChatControllerProvider.notifier);
    _input.addListener(_onInputChanged);
    final known = widget.initialOrder ?? _findLive(widget.orderId);
    if (known != null && known.id.isNotEmpty) _order = known;
    // Show the loader on the first frame; start once the screen is built (both
    // paths below call setState).
    _orderLoading = _order == null;
    _historyLoading = _order != null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final order = _order;
      if (order != null) {
        _start(order);
      } else {
        _fetchOrder();
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final t in _echoTimers.values) {
      t.cancel();
    }
    final id = _orderMongoId;
    if (_chatRegistered && id != null) _chat.closeChat(id);
    _input.removeListener(_onInputChanged);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  OrderModel? _findLive(String id) {
    final list = ref.read(liveOrdersControllerProvider).value;
    if (list == null) return null;
    for (final o in list) {
      if (o.id == id || o.displayId == id) return o;
    }
    return null;
  }

  Future<void> _fetchOrder() async {
    setState(() {
      _orderLoading = true;
      _orderError = null;
    });
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .getById(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _orderLoading = false;
      });
      _start(order);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _orderError = e;
        _orderLoading = false;
      });
    }
  }

  /// History only: asked for by the caller, or the order is finished.
  bool _isReadOnly(OrderModel? order) =>
      widget.readOnly ||
      (order != null && isOrderChatHistoryOnly(order.orderStatus));

  void _start(OrderModel order) {
    if (_orderMongoId != null) return;
    final id = order.id;
    _orderMongoId = id;
    _messages = _chat.messagesFor(id);
    if (_isReadOnly(order)) {
      // Read-only history: no room join, no live listener, no sending.
      _loadHistory();
      return;
    }
    _sub = _chat.incoming
        .where((m) => m.belongsTo(id, orderCode: order.displayId))
        .listen(_onIncoming);
    _chatRegistered = true;
    _chat.openChat(id, orderCode: order.formattedDisplayId);
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final id = _orderMongoId;
    if (id == null) return;
    setState(() {
      _historyLoading = true;
      _historyError = null;
    });
    try {
      final history = await ref.read(orderChatRepositoryProvider).history(id);
      if (!mounted) return;
      setState(() {
        _historyUnavailable = history.unavailable;
        if (!history.unavailable) {
          _messages = _chat.addHistory(id, history.messages);
          _dropConfirmedPending();
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _historyError = apiErrorMessage(
          e,
          'Couldn\'t load earlier messages.',
        ),
      );
    } finally {
      if (mounted) setState(() => _historyLoading = false);
    }
  }

  void _onIncoming(OrderChatMessage message) {
    final id = _orderMongoId;
    if (id == null || !mounted) return;
    setState(() {
      _messages = _chat.messagesFor(id);
      final i = matchPendingEcho(_pending, message);
      if (i >= 0) {
        _echoTimers.remove(_pending[i].localId)?.cancel();
        _pending.removeAt(i);
      }
    });
    _scrollToLatest();
  }

  /// Pending messages already in the loaded history (echo missed while the
  /// screen was busy) are confirmed.
  void _dropConfirmedPending() {
    final mine = _messages.where((m) => m.isMine).toList();
    for (final m in mine.reversed) {
      final i = matchPendingEcho(_pending, m);
      if (i < 0) continue;
      if (m.createdAt.isBefore(
        _pending[i].sentAt.subtract(const Duration(seconds: 30)),
      )) {
        continue;
      }
      _echoTimers.remove(_pending[i].localId)?.cancel();
      _pending.removeAt(i);
    }
  }

  void _onInputChanged() => setState(() {});

  OrderModel? get _currentOrder {
    final live = ref.watch(liveOrdersControllerProvider).value;
    final id = _orderMongoId ?? widget.orderId;
    if (live != null) {
      for (final o in live) {
        if (o.id == id || o.displayId == id) return o;
      }
    }
    return _order;
  }

  String get _senderName =>
      ref.read(restaurantProfileControllerProvider).value?.restaurantName ?? '';

  Future<void> _send({required bool canSend}) async {
    final text = normalizeChatText(_input.text);
    if (text.isEmpty || !canSend) return;
    final pending = PendingChatMessage(
      localId: 'local-${_localSeq++}',
      text: text,
      sentAt: DateTime.now(),
    );
    setState(() => _pending.add(pending));
    _input.clear();
    _scrollToLatest();
    await _dispatch(pending);
  }

  Future<void> _retry(PendingChatMessage pending, {required bool canSend}) {
    if (!canSend) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Can\'t send right now. Try again in a moment.'),
          ),
        );
      return Future.value();
    }
    HapticFeedback.selectionClick();
    // Moves to the bottom, as a fresh send.
    setState(() {
      _pending.remove(pending);
      _pending.add(pending);
    });
    _scrollToLatest();
    return _dispatch(pending);
  }

  Future<void> _dispatch(PendingChatMessage pending) async {
    final id = _orderMongoId;
    if (id == null) return;
    setState(() {
      pending.failed = false;
      pending.sentAt = DateTime.now();
    });
    final sent = await _chat.send(id, pending.text, senderName: _senderName);
    if (!mounted || !_pending.contains(pending)) return;
    if (!sent) {
      setState(() => pending.failed = true);
      return;
    }
    _echoTimers[pending.localId]?.cancel();
    _echoTimers[pending.localId] = Timer(orderChatEchoTimeout, () {
      _echoTimers.remove(pending.localId);
      if (!mounted || !_pending.contains(pending)) return;
      setState(() => pending.failed = true);
    });
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      // The list is reversed: the latest message sits at offset 0.
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final order = _currentOrder;
    final connected = ref.watch(
      orderChatControllerProvider.select((s) => s.connected),
    );
    final readOnly = _isReadOnly(order);
    final chatOpen =
        order != null && !readOnly && isOrderChatOpen(order.orderStatus);
    final canSend = chatOpen && connected && _orderMongoId != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/orders'),
        ),
        titleSpacing: 0,
        title: _ChatTitle(
          order: order,
          fallbackId: widget.orderId,
          chatOpen: chatOpen,
          connected: connected,
          readOnly: readOnly,
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: _buildBody(
              context,
              order,
              chatOpen,
              canSend,
              isDark,
              readOnly,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    OrderModel? order,
    bool chatOpen,
    bool canSend,
    bool isDark,
    bool readOnly,
  ) {
    if (order == null) {
      if (_orderLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _orderError == null
                    ? 'Order not found.'
                    : apiErrorMessage(_orderError!, 'Failed to load order.'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchOrder,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (_historyLoading && _messages.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        if (readOnly)
          _NoticeStrip(
            icon: Icons.check_circle_outline_rounded,
            text: 'Order completed — messages are read-only',
            color: StatusColors.success,
            background: isDark
                ? StatusColors.success.withValues(alpha: 0.15)
                : StatusColors.successBg,
          )
        else if (!chatOpen)
          _NoticeStrip(
            icon: Icons.lock_outline_rounded,
            text:
                'This order is no longer active, so the chat is closed. '
                'You can still read the messages.',
            color: StatusColors.pending,
            background: isDark
                ? StatusColors.pending.withValues(alpha: 0.15)
                : StatusColors.pendingBg,
          ),
        if (_historyUnavailable)
          _NoticeStrip(
            icon: Icons.info_outline_rounded,
            text: readOnly || !chatOpen
                ? 'Earlier messages couldn\'t be loaded for this order.'
                : 'Earlier messages couldn\'t be loaded. New messages appear '
                      'here as they arrive.',
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
            background: isDark
                ? AppColors.surfaceVariantDark
                : AppColors.surfaceVariantLight,
          ),
        if (_historyError != null)
          _NoticeStrip(
            icon: Icons.refresh_rounded,
            text: '$_historyError Tap to retry.',
            color: StatusColors.failed,
            background: isDark
                ? StatusColors.failed.withValues(alpha: 0.15)
                : StatusColors.failedBg,
            onTap: _historyLoading ? null : _loadHistory,
          ),
        Expanded(child: _buildMessages(context, isDark, canSend, readOnly)),
        if (chatOpen) _buildComposer(context, canSend, isDark),
      ],
    );
  }

  Widget _buildMessages(
    BuildContext context,
    bool isDark,
    bool canSend,
    bool readOnly,
  ) {
    if (_messages.isEmpty && _pending.isEmpty) {
      if (_historyLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return _EmptyChat(isDark: isDark, readOnly: readOnly);
    }

    // Oldest first, with a day heading where the day changes; then this
    // device's unconfirmed messages.
    final entries = <Object>[];
    DateTime? lastDay;
    for (final m in _messages) {
      final day = DateUtils.dateOnly(m.createdAt);
      if (lastDay == null || day != lastDay) {
        entries.add(day);
        lastDay = day;
      }
      entries.add(m);
    }
    entries.addAll(_pending);
    final reversed = entries.reversed.toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final bubbleMax = constraints.maxWidth * 0.78;
        return ListView.builder(
          controller: _scroll,
          reverse: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          itemCount: reversed.length,
          itemBuilder: (context, index) {
            final entry = reversed[index];
            if (entry is DateTime) return _DayHeading(day: entry);
            if (entry is OrderChatMessage) {
              return _MessageBubble(
                key: ValueKey(entry.id),
                text: entry.text,
                mine: entry.isMine,
                label: entry.isMine ? null : entry.senderLabel,
                time: entry.createdAt,
                maxWidth: bubbleMax,
                isDark: isDark,
                senderRole: entry.senderRole,
              );
            }
            final pending = entry as PendingChatMessage;
            return _MessageBubble(
              key: ValueKey(pending.localId),
              text: pending.text,
              mine: true,
              time: pending.sentAt,
              maxWidth: bubbleMax,
              isDark: isDark,
              senderRole: ChatSenderRole.restaurant,
              pending: !pending.failed,
              failed: pending.failed,
              onRetry: pending.failed
                  ? () => _retry(pending, canSend: canSend)
                  : null,
            );
          },
        );
      },
    );
  }

  Widget _buildComposer(BuildContext context, bool canSend, bool isDark) {
    final hasText = _input.text.trim().isNotEmpty;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: BorderSide(
        color: isDark ? AppColors.borderDark : AppColors.borderLight,
      ),
    );
    return Material(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderSubtle,
            ),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                maxLength: orderChatMaxLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                enabled: _orderMongoId != null,
                style: const TextStyle(fontSize: 15),
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) {
                      if (currentLength == 0) return null;
                      final atLimit = currentLength >= orderChatMaxLength;
                      return Text(
                        '$currentLength/$orderChatMaxLength',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: atLimit
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: atLimit
                              ? StatusColors.failed
                              : (isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight),
                        ),
                      );
                    },
                decoration: InputDecoration(
                  hintText: canSend ? 'Type a message…' : 'Connecting…',
                  isDense: true,
                  filled: true,
                  fillColor: isDark
                      ? AppColors.surfaceVariantDark
                      : AppColors.surfaceVariantLight,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  border: border,
                  enabledBorder: border,
                  disabledBorder: border,
                  focusedBorder: border.copyWith(
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Padding(
              // Lines the button up with the field, above the counter.
              padding: EdgeInsets.only(bottom: hasText ? 22 : 0),
              child: IconButton.filled(
                tooltip: 'Send',
                onPressed: canSend && hasText
                    ? () => _send(canSend: canSend)
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primaryAlpha(0.3),
                  disabledForegroundColor: Colors.white,
                  minimumSize: const Size(44, 44),
                ),
                icon: const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatTitle extends StatelessWidget {
  const _ChatTitle({
    required this.order,
    required this.fallbackId,
    required this.chatOpen,
    required this.connected,
    this.readOnly = false,
  });

  final OrderModel? order;
  final String fallbackId;
  final bool chatOpen;
  final bool connected;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final code = order?.formattedDisplayId ?? fallbackId;
    final customer = order?.customerName ?? '';
    final Color dot;
    final String status;
    if (readOnly) {
      dot = StatusColors.success;
      status = 'Chat history';
    } else if (!chatOpen) {
      dot = Colors.grey;
      status = 'Chat closed';
    } else if (connected) {
      dot = StatusColors.success;
      status = 'Live';
    } else {
      dot = StatusColors.pending;
      status = 'Connecting…';
    }
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Order #$code',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                customer.isEmpty ? status : '$status · $customer',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: secondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoticeStrip extends StatelessWidget {
  const _NoticeStrip({
    required this.icon,
    required this.text,
    required this.color,
    required this.background,
    this.onTap,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.isDark, this.readOnly = false});

  final bool isDark;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    // Scrollable so it still fits above the keyboard on a small phone.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.primaryTintDark
                          : AppColors.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    readOnly ? 'No messages' : 'No messages yet',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    readOnly
                        ? 'No messages were exchanged about this order.'
                        : 'Messages with the customer and the delivery '
                              'partner about this order show here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: secondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayHeading extends StatelessWidget {
  const _DayHeading({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final label = day == today
        ? 'Today'
        : day == today.subtract(const Duration(days: 1))
        ? 'Yesterday'
        : DateFormat('d MMM yyyy').format(day);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.surfaceVariantDark
                : AppColors.surfaceVariantLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.text,
    required this.mine,
    required this.time,
    required this.maxWidth,
    required this.isDark,
    required this.senderRole,
    this.label,
    this.pending = false,
    this.failed = false,
    this.onRetry,
  });

  final String text;
  final bool mine;
  final String? label;
  final DateTime time;
  final double maxWidth;
  final bool isDark;
  final ChatSenderRole senderRole;
  final bool pending;
  final bool failed;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final Color bg;
    final Color fg;
    if (mine) {
      bg = failed ? AppColors.primaryAlpha(0.55) : AppColors.primary;
      fg = Colors.white;
    } else {
      bg = isDark ? AppColors.darkContainer : AppColors.surfaceVariantLight;
      fg = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    }
    const r = Radius.circular(18);
    const tail = Radius.circular(4);
    final radius = BorderRadius.only(
      topLeft: r,
      topRight: r,
      bottomLeft: mine ? r : tail,
      bottomRight: mine ? tail : r,
    );
    final timeText = DateFormat('h:mm a').format(time);

    Widget status;
    if (failed) {
      status = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 13,
            color: StatusColors.failed,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'Not sent · Tap to retry',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: StatusColors.failed,
              ),
            ),
          ),
        ],
      );
    } else if (pending) {
      status = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_rounded, size: 12, color: secondary),
          const SizedBox(width: 4),
          Text('Sending…', style: TextStyle(fontSize: 11, color: secondary)),
        ],
      );
    } else {
      status = Text(timeText, style: TextStyle(fontSize: 11, color: secondary));
    }

    final labelColor = senderRole == ChatSenderRole.driver
        ? AppColors.primaryDark
        : secondary;

    final bubble = Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 3),
            child: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
            ),
          ),
        Opacity(
          opacity: pending ? 0.75 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: radius,
              border: failed ? Border.all(color: StatusColors.failed) : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                text,
                style: TextStyle(color: fg, fontSize: 15, height: 1.3),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
          child: status,
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: onRetry == null
              ? bubble
              : Semantics(
                  button: true,
                  label: 'Message not sent. Tap to retry.',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onRetry,
                    child: bubble,
                  ),
                ),
        ),
      ),
    );
  }
}
