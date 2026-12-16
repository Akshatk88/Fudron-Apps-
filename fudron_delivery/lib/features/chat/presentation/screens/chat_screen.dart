import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:food_user_application/core/error/result.dart';
import 'package:food_user_application/core/services/haptic_service.dart';
import 'package:food_user_application/core/services/socket_service.dart';
import 'package:food_user_application/features/auth/application/auth_controller.dart';
import 'package:food_user_application/features/auth/application/auth_state.dart';
import 'package:food_user_application/features/chat/application/order_chat_inbox.dart';
import 'package:food_user_application/features/chat/data/chat_repository.dart';
import 'package:food_user_application/features/chat/data/models/chat_message.dart';
import 'package:food_user_application/features/chat/domain/order_chat_rules.dart';
import 'package:food_user_application/features/orders/application/orders_controller.dart';
import 'package:food_user_application/features/orders/application/orders_state.dart';
import 'package:food_user_application/features/orders/data/models/delivery_order.dart';

/// The order's chat thread, shared by the customer, the restaurant and this
/// rider.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.order, this.readOnly = false});

  final DeliveryOrder order;
  final bool readOnly;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  static const _quickReplies = [
    'On my way',
    "I've reached",
    'Please come to the gate',
    'Running a few minutes late',
  ];

  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  late final SocketService _socket;
  late final OrderChatInbox _inbox;

  List<ChatMessage> _messages = const [];
  bool _loading = true;
  bool _historyUnavailable = false;
  String? _historyError;
  bool _connected = false;

  /// Sends go out one at a time, at least [OrderChatRules.minSendInterval]
  /// apart (the server drops faster ones).
  Future<void> _sendChain = Future.value();
  DateTime? _lastEmitAt;
  final Map<String, Timer> _echoTimers = {};

  StreamSubscription<Map<String, dynamic>>? _messageSub;
  StreamSubscription<bool>? _connectionSub;

  String get _orderId => widget.order.id;

  bool get _readOnly => widget.readOnly;

  @override
  void initState() {
    super.initState();
    _socket = ref.read(socketServiceProvider);
    _inbox = ref.read(orderChatInboxProvider.notifier);
    _connected = _socket.isConnected;
    if (_readOnly) {
      // History only: nothing live to join or listen to.
      _loadHistory(initial: true);
      return;
    }
    _messageSub = _socket.onChatMessage.listen(_onSocketMessage);
    _connectionSub = _socket.onConnectionChange.listen(_onConnectionChange);
    _socket.joinTracking(_orderId);
    _textController.addListener(_onTextChanged);
    _inbox.opened(_orderId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _inbox.markRead(_orderId);
    });
    _loadHistory(initial: true);
  }

  @override
  void dispose() {
    if (!_readOnly) _inbox.closed(_orderId);
    _messageSub?.cancel();
    _connectionSub?.cancel();
    for (final t in _echoTimers.values) {
      t.cancel();
    }
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String? get _partnerId {
    final auth = ref.read(authControllerProvider);
    return auth is AuthAuthenticated ? auth.user.id : null;
  }

  String get _riderName {
    final auth = ref.read(authControllerProvider);
    return auth is AuthAuthenticated ? auth.user.name.trim() : '';
  }

  /// [quiet]: a background re-read (after a reconnect) that shows nothing while
  /// loading and no error.
  Future<void> _loadHistory({bool quiet = false, bool initial = false}) async {
    if (!quiet && !initial) {
      setState(() {
        _loading = _messages.isEmpty;
        _historyError = null;
      });
    }
    final result = await ref.read(chatRepositoryProvider).getHistory(_orderId);
    if (!mounted) return;
    result.when(
      success: (history) => setState(() {
        _historyUnavailable = !history.available;
        _historyError = null;
        if (history.available) {
          _messages = ChatThread.withHistory(
            history.messages.where((m) => m.belongsToRiderChat).toList(),
            _messages,
          );
        }
        _loading = false;
      }),
      failure: (error) => setState(() {
        if (!quiet) _historyError = error.message;
        _loading = false;
      }),
    );
  }

  void _onConnectionChange(bool connected) {
    if (!mounted) return;
    setState(() => _connected = connected);
    if (!connected) return;
    // A reconnect is a new socket session: rejoin the room, and pick up what
    // was said while offline.
    _socket.joinTracking(_orderId);
    if (!_historyUnavailable) _loadHistory(quiet: true);
  }

  void _onSocketMessage(Map<String, dynamic> data) {
    final message = ChatMessage.tryParse(data);
    if (message == null || message.orderId != _orderId) return;
    if (!message.belongsToRiderChat) return;
    final next = ChatThread.merge(_messages, message);
    if (identical(next, _messages)) return;
    // The echo confirmed a pending send: stop its timeout.
    for (final local in _messages.where((m) => m.isLocal)) {
      if (!next.contains(local)) _echoTimers.remove(local.id)?.cancel();
    }
    setState(() => _messages = next);
    _scrollToLatest();
  }

  void _onTextChanged() => setState(() {});

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      // The list is reversed: offset 0 is the newest message.
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _send([String? raw]) {
    final text = OrderChatRules.normalize(raw ?? _textController.text);
    if (text.isEmpty) return;
    if (raw == null) _textController.clear();
    HapticService.light();

    final pending = ChatMessage.pending(
      orderId: _orderId,
      text: text,
      senderId: _partnerId ?? '',
      senderName: _riderName,
    );
    setState(() => _messages = [..._messages, pending]);
    _scrollToLatest();
    _sendChain = _sendChain.then((_) => _emit(pending));
  }

  Future<void> _emit(ChatMessage pending) async {
    final last = _lastEmitAt;
    if (last != null) {
      // A little over the server's one-per-second limit.
      final wait =
          OrderChatRules.minSendInterval +
          const Duration(milliseconds: 100) -
          DateTime.now().difference(last);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    if (!mounted) return;
    if (!_messages.any((m) => m.id == pending.id && m.isPending)) return;

    final sent = _socket.sendChatMessage(
      orderMongoId: _orderId,
      text: pending.text,
      senderName: _riderName,
      // Refused by the server: show "not sent" now, not after the timeout.
      onRejected: (_) => _markFailed(pending.id),
    );
    _lastEmitAt = DateTime.now();
    if (!sent) {
      _markFailed(pending.id);
      return;
    }
    _echoTimers[pending.id] = Timer(
      OrderChatRules.echoTimeout,
      () => _markFailed(pending.id),
    );
  }

  void _markFailed(String localId) {
    _echoTimers.remove(localId)?.cancel();
    if (!mounted) return;
    final next = ChatThread.markFailed(_messages, localId);
    if (!identical(next, _messages)) setState(() => _messages = next);
  }

  void _retry(ChatMessage failed) {
    setState(() {
      _messages = _messages.where((m) => m.id != failed.id).toList();
    });
    _send(failed.text);
  }

  String _liveStatus(OrdersState orders) {
    if (orders is OrdersLoaded) {
      return orders.activeOrderById(_orderId)?.orderStatus ?? '';
    }
    return widget.order.orderStatus;
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersControllerProvider);
    final isActiveOrder =
        orders is! OrdersLoaded || orders.activeOrderById(_orderId) != null;
    final chatOpen =
        !_readOnly &&
        isActiveOrder &&
        OrderChatRules.allowsChat(_liveStatus(orders));

    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final bgColor = isDarkMode
        ? const Color(0xFF121212)
        : const Color(0xFFF5F5F5);
    final textColor = isDarkMode ? Colors.white : const Color(0xFF1E1E1E);
    final customer = widget.order.customerName.trim();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0.5,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            HapticService.light();
            Navigator.of(context).maybePop();
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              customer.isNotEmpty ? customer : 'Customer',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.sp,
                color: textColor,
              ),
            ),
            Row(
              children: [
                if (_readOnly)
                  Icon(Icons.history_rounded, size: 12, color: Colors.grey[500])
                else
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _connected
                          ? const Color(0xFF22A45D)
                          : Colors.orange,
                    ),
                  ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    '${_readOnly ? 'Chat history' : (_connected ? 'Live' : 'Connecting…')}'
                    '${widget.order.orderCode.isNotEmpty ? ' · Order #${widget.order.orderCode}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.sp, color: Colors.grey[500]),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_historyUnavailable)
            _note(
              isDarkMode,
              Icons.history_toggle_off_rounded,
              _readOnly
                  ? "This order's chat history isn't available."
                  : "Earlier messages can't be loaded right now. New "
                        'messages appear here live.',
            ),
          if (_historyError != null)
            _note(
              isDarkMode,
              Icons.cloud_off_rounded,
              "Couldn't load earlier messages.",
              action: TextButton(
                onPressed: _loadHistory,
                child: const Text('Retry'),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                ? _buildEmptyState(textColor)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final maxBubble = constraints.maxWidth * 0.78 > 480
                          ? 480.0
                          : constraints.maxWidth * 0.78;
                      return ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 12.h,
                        ),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) => _buildBubble(
                          theme,
                          isDarkMode,
                          _messages[_messages.length - 1 - index],
                          maxBubble,
                        ),
                      );
                    },
                  ),
          ),
          if (_readOnly)
            SafeArea(
              top: false,
              child: _note(
                isDarkMode,
                Icons.check_circle_outline_rounded,
                'Order completed — messages are read-only',
                success: true,
              ),
            )
          else if (chatOpen)
            _buildComposer(theme, isDarkMode)
          else
            SafeArea(
              top: false,
              child: _note(
                isDarkMode,
                Icons.lock_outline_rounded,
                'Chat is closed — this order is no longer active.',
              ),
            ),
        ],
      ),
    );
  }

  /// A one-line banner; [success] makes it green (read-only history).
  Widget _note(
    bool isDarkMode,
    IconData icon,
    String text, {
    Widget? action,
    bool success = false,
  }) {
    const green = Color(0xFF1E8E4E);
    final background = success
        ? (isDarkMode ? green.withValues(alpha: 0.18) : const Color(0xFFE8F7EE))
        : (isDarkMode ? Colors.white10 : const Color(0xFFFFF6E3));
    final foreground = success
        ? (isDarkMode ? const Color(0xFF6FD69A) : green)
        : null;
    return Container(
      width: double.infinity,
      color: background,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      child: Row(
        children: [
          Icon(icon, size: 16, color: foreground ?? Colors.grey[600]),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.sp,
                color: foreground ?? Colors.grey[700],
                fontWeight: success ? FontWeight.w600 : null,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }

  Widget _buildEmptyState(Color textColor) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 40,
              color: Colors.grey[400],
            ),
            SizedBox(height: 12.h),
            Text(
              'No messages yet',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.sp,
                color: textColor,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              _readOnly
                  ? 'No messages were exchanged for this order.'
                  : 'Messages with the customer and the restaurant for this '
                        'order appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500], fontSize: 12.sp),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(ThemeData theme, bool isDarkMode) {
    final length = _textController.text.length;
    final canSend = _textController.text.trim().isNotEmpty;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24.r),
      borderSide: BorderSide.none,
    );

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(12.w, 8, 12.w, 0),
                itemCount: _quickReplies.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => ActionChip(
                  label: Text(
                    _quickReplies[i],
                    style: TextStyle(fontSize: 12.sp),
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _send(_quickReplies[i]),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(12.w, 8, 12.w, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(
                          OrderChatRules.maxLength,
                        ),
                      ],
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Type a message…',
                        filled: true,
                        fillColor: isDarkMode ? Colors.white10 : Colors.white,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 12,
                        ),
                        border: border,
                        // Explicit, or the theme's bordered enabled/focused
                        // borders replace the pill shape.
                        enabledBorder: border,
                        focusedBorder: border,
                        suffixText: length >= OrderChatRules.maxLength - 100
                            ? '$length/${OrderChatRules.maxLength}'
                            : null,
                        suffixStyle: TextStyle(
                          fontSize: 11,
                          color: length >= OrderChatRules.maxLength
                              ? Colors.redAccent
                              : Colors.grey[500],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Send',
                    child: GestureDetector(
                      onTap: canSend ? _send : null,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: canSend
                              ? theme.primaryColor
                              : theme.primaryColor.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(
    ThemeData theme,
    bool isDarkMode,
    ChatMessage message,
    double maxWidth,
  ) {
    final isMine = message.isMine(_partnerId);
    final bubbleColor = isMine
        ? theme.primaryColor.withValues(alpha: message.isPending ? 0.7 : 1)
        : (isDarkMode ? Colors.white10 : Colors.white);
    final textColor = isMine
        ? Colors.white
        : (isDarkMode ? Colors.white : Colors.black87);
    final time = TimeOfDay.fromDateTime(message.createdAt).format(context);
    final metaStyle = TextStyle(fontSize: 10.5, color: Colors.grey[500]);

    Widget meta;
    if (message.isFailed) {
      meta = Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.error_outline_rounded, size: 13, color: Colors.redAccent),
          SizedBox(width: 4),
          Text(
            'Not sent · Tap to retry',
            style: TextStyle(fontSize: 11, color: Colors.redAccent),
          ),
        ],
      );
    } else if (isMine) {
      meta = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(time, style: metaStyle),
          const SizedBox(width: 4),
          Icon(
            message.isPending ? Icons.schedule_rounded : Icons.done_rounded,
            size: 12,
            color: Colors.grey[500],
          ),
        ],
      );
    } else {
      meta = Text(time, style: metaStyle);
    }

    final bubble = Column(
      crossAxisAlignment: isMine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        if (!isMine)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 3),
            child: Text(
              message.senderLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: message.senderRole == ChatMessage.roleRestaurant
                    ? Colors.deepOrange
                    : theme.primaryColor,
              ),
            ),
          ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10),
          constraints: BoxConstraints(maxWidth: maxWidth),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            message.text,
            style: TextStyle(color: textColor, fontSize: 14.sp),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
          child: meta,
        ),
      ],
    );

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 10.h),
        child: message.isFailed
            ? GestureDetector(onTap: () => _retry(message), child: bubble)
            : bubble,
      ),
    );
  }
}
