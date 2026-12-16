import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/chat_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../viewmodels/chat_viewmodel.dart';

export '../viewmodels/chat_viewmodel.dart' show ChatArgs, ChatPeer;

/// Real-time order chat — ONE conversation of [ChatArgs.orderId]: the customer
/// with the restaurant, or the customer with the delivery partner
/// ([ChatArgs.focus]).
class ChatScreen extends ConsumerStatefulWidget {
  final ChatArgs args;
  const ChatScreen({super.key, required this.args});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  bool _showNewMessagesPill = false;

  /// Content never stretches wider than this on tablets.
  static const double _maxContentWidth = 720;

  /// The list is reversed, so "at the bottom" means offset ≈ 0.
  bool get _isNearBottom {
    if (!_scrollController.hasClients) return true;
    return _scrollController.position.pixels <= 120;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
    _controller.addListener(_onTextChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Catch up on anything that arrived while backgrounded.
      ref.read(orderChatProvider(widget.args).notifier).retry();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_showNewMessagesPill && _isNearBottom) {
      setState(() => _showNewMessagesPill = false);
    }
  }

  void _onTextChanged() => setState(() {});

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _send() {
    final text = _controller.text;
    if (OrderChat.normalize(text).isEmpty) return;
    Haptics.light();
    ref.read(orderChatProvider(widget.args).notifier).send(text);
    _controller.clear();
    _scrollToBottom();
  }

  /// "Chat with `restaurant name`" / "Chat with `partner name`", with the
  /// generic titles until the name is known.
  String _title(BuildContext context, OrderChatState state) {
    final l10n = context.l10n;
    switch (widget.args.focus) {
      case ChatPeer.restaurant:
        final name = state.restaurantName.trim();
        return name.isEmpty ? l10n.chatWithRestaurant : l10n.chatWithName(name);
      case ChatPeer.driver:
        final name = state.partnerName.trim();
        return name.isEmpty
            ? l10n.orderChatWithDeliveryPartner
            : l10n.chatWithName(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = orderChatProvider(widget.args);
    final state = ref.watch(provider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final bg = isDark ? AppColors.backgroundDark : const Color(0xFFF4F5F7);

    ref.listen<OrderChatState>(provider, (previous, next) {
      if (previous == null) return;
      final nextThread = next.thread;
      if (nextThread.length <= previous.thread.length) return;
      final last = nextThread.last;
      if (last.isMine || _isNearBottom) {
        _scrollToBottom();
        if (_showNewMessagesPill) setState(() => _showNewMessagesPill = false);
      } else if (!_showNewMessagesPill) {
        setState(() => _showNewMessagesPill = true);
      }
    });

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textColor),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Row(
          children: [
            _PeerAvatar(focus: widget.args.focus),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _title(context, state),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  _ConnectionLine(state: state, secondary: secondary),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              children: [
                _OrderStrip(state: state, isDark: isDark, secondary: secondary),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: _buildBody(state, isDark, textColor, secondary),
                      ),
                      if (_showNewMessagesPill)
                        Positioned(
                          bottom: 12.h,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: _NewMessagesPill(
                              onTap: () {
                                _scrollToBottom();
                                setState(() => _showNewMessagesPill = false);
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (state.forbidden)
                  const SizedBox.shrink()
                else if (state.isClosed && state.isCompleted)
                  _CompletedNote(isDark: isDark)
                else if (state.isClosed)
                  _ClosedNote(isDark: isDark, secondary: secondary)
                else
                  _buildComposer(state, isDark, textColor, secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    OrderChatState state,
    bool isDark,
    Color textColor,
    Color secondary,
  ) {
    if (state.isLoading && state.messages.isEmpty) {
      return const SkeletonChatList();
    }
    if (state.error != null && state.messages.isEmpty) {
      return _ErrorView(
        message: state.error!,
        secondary: secondary,
        textColor: textColor,
        onRetry: state.forbidden
            ? null
            : () => ref.read(orderChatProvider(widget.args).notifier).retry(),
      );
    }
    // Only this conversation's messages (restaurant OR delivery partner).
    final messages = state.thread;
    if (messages.isEmpty) {
      return _EmptyView(
        peer: widget.args.focus,
        textColor: textColor,
        secondary: secondary,
      );
    }

    final count = messages.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final bubbleMax = (constraints.maxWidth * 0.78).clamp(180.0, 520.0);
        return ListView.builder(
          controller: _scrollController,
          reverse: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 12.h),
          itemCount: count,
          itemBuilder: (context, reversedIndex) {
            final index = count - 1 - reversedIndex;
            final message = messages[index];
            final previous = index > 0 ? messages[index - 1] : null;
            final showDay =
                previous == null ||
                !_sameDay(previous.createdAt, message.createdAt);
            final groupedWithPrevious =
                previous != null &&
                !showDay &&
                previous.senderRole == message.senderRole &&
                previous.senderId == message.senderId;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showDay)
                  _DayChip(
                    date: message.createdAt,
                    isDark: isDark,
                    secondary: secondary,
                  ),
                _MessageBubble(
                  message: message,
                  maxWidth: bubbleMax,
                  isDark: isDark,
                  textColor: textColor,
                  secondary: secondary,
                  showSender: !message.isMine && !groupedWithPrevious,
                  restaurantName: state.restaurantName,
                  partnerName: state.partnerName,
                  onRetry: message.isFailed && message.clientId != null
                      ? () {
                          Haptics.light();
                          ref
                              .read(orderChatProvider(widget.args).notifier)
                              .retrySend(message.clientId!);
                        }
                      : null,
                ),
              ],
            );
          },
        );
      },
    );
  }

  static bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return true;
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  Widget _buildComposer(
    OrderChatState state,
    bool isDark,
    Color textColor,
    Color secondary,
  ) {
    final length = _controller.text.length;
    final hasText = OrderChat.normalize(_controller.text).isNotEmpty;
    final enabled = state.canSend;
    final showCounter = length >= OrderChat.maxLength - 100;

    return Container(
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 8.w, 8.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: enabled,
                  style: TextStyle(color: textColor, fontSize: 14.sp),
                  maxLength: OrderChat.maxLength,
                  maxLines: 5,
                  minLines: 1,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: context.l10n.chatTypeMessage,
                    hintStyle: TextStyle(color: secondary, fontSize: 14.sp),
                    counterText: '',
                    isDense: true,
                    filled: true,
                    fillColor: isDark
                        ? AppColors.cardDark
                        : AppColors.secondarySurfaceLight,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 11.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide.none,
                    ),
                    // Without these the theme's outlined borders win.
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide.none,
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
                if (showCounter)
                  Padding(
                    padding: EdgeInsets.only(top: 4.h, right: 8.w),
                    child: Text(
                      '$length/${OrderChat.maxLength}',
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: length >= OrderChat.maxLength
                            ? AppColors.error
                            : secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Semantics(
            button: true,
            label: context.l10n.chatSend,
            child: Material(
              color: enabled && hasText
                  ? AppColors.primary
                  : (isDark ? AppColors.darkContainer : AppColors.neutral200),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: enabled && hasText ? _send : null,
                child: SizedBox(
                  width: 44.r,
                  height: 44.r,
                  child: Icon(
                    Icons.send_rounded,
                    color: enabled && hasText ? Colors.white : secondary,
                    size: 20.r,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeerAvatar extends StatelessWidget {
  final ChatPeer focus;
  const _PeerAvatar({required this.focus});

  @override
  Widget build(BuildContext context) {
    final icon = switch (focus) {
      ChatPeer.restaurant => Icons.storefront_rounded,
      ChatPeer.driver => Icons.delivery_dining_rounded,
    };
    return Container(
      width: 38.r,
      height: 38.r,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: AppColors.primary, size: 20.r),
    );
  }
}

class _ConnectionLine extends StatelessWidget {
  final OrderChatState state;
  final Color secondary;
  const _ConnectionLine({required this.state, required this.secondary});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final String label;
    final Color dot;
    if (state.isClosed) {
      label = l10n.chatStatusClosed;
      dot = secondary;
    } else if (state.connected) {
      label = l10n.chatOnline;
      dot = AppColors.success;
    } else if (state.isLoading) {
      label = l10n.chatConnecting;
      dot = AppColors.warning;
    } else {
      label = l10n.chatReconnecting;
      dot = AppColors.warning;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7.r,
          height: 7.r,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        SizedBox(width: 5.w),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: secondary,
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Thin strip under the app bar: which order this is, and who's in it.
class _OrderStrip extends StatelessWidget {
  final OrderChatState state;
  final bool isDark;
  final Color secondary;
  const _OrderStrip({
    required this.state,
    required this.isDark,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    final orderRef = state.orderRef;
    if (orderRef.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 7.h),
      color: isDark
          ? AppColors.cardDark
          : AppColors.primary.withValues(alpha: 0.06),
      child: Row(
        children: [
          Icon(Icons.receipt_long_rounded, size: 14.r, color: secondary),
          SizedBox(width: 6.w),
          Expanded(
            child: Text(
              state.peer == ChatPeer.driver
                  ? context.l10n.chatOrderSubtitlePartner(orderRef)
                  : context.l10n.chatOrderSubtitleRestaurant(orderRef),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                color: secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime? date;
  final bool isDark;
  final Color secondary;
  const _DayChip({
    required this.date,
    required this.isDark,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    final d = date?.toLocal();
    if (d == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    final l10n = context.l10n;
    final label = diff == 0
        ? l10n.chatToday
        : diff == 1
        ? l10n.chatYesterday
        : DateFormat.yMMMd(l10n.localeName).format(d);
    return Center(
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            color: secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final OrderChatMessage message;
  final double maxWidth;
  final bool isDark;
  final Color textColor;
  final Color secondary;
  final bool showSender;
  final String restaurantName;
  final String partnerName;
  final VoidCallback? onRetry;

  const _MessageBubble({
    required this.message,
    required this.maxWidth,
    required this.isDark,
    required this.textColor,
    required this.secondary,
    required this.showSender,
    required this.restaurantName,
    required this.partnerName,
    this.onRetry,
  });

  static const Color _driverColor = Color(0xFF1FA855);

  String _senderLabel(BuildContext context) {
    final l10n = context.l10n;
    final role = message.isRestaurant
        ? l10n.chatSenderRestaurant
        : message.isDriver
        ? l10n.chatSenderDriver
        : '';
    final fallbackName = message.isRestaurant ? restaurantName : partnerName;
    final name = message.senderName.isNotEmpty
        ? message.senderName
        : fallbackName;
    if (role.isEmpty) return name;
    if (name.isEmpty || name == role) return role;
    return '$role · $name';
  }

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final l10n = context.l10n;
    final time = message.createdAt == null
        ? ''
        : DateFormat.jm(l10n.localeName).format(message.createdAt!.toLocal());
    final bubbleColor = mine
        ? (message.isFailed
              ? AppColors.primary.withValues(alpha: 0.55)
              : AppColors.primary)
        : (isDark ? AppColors.cardDark : Colors.white);
    final onBubble = mine ? Colors.white : textColor;
    final metaColor = mine ? Colors.white.withValues(alpha: 0.8) : secondary;
    final senderColor = message.isDriver ? _driverColor : AppColors.primary;

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 10.w, 6.h),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16.r),
          topRight: Radius.circular(16.r),
          bottomLeft: Radius.circular(mine ? 16.r : 4.r),
          bottomRight: Radius.circular(mine ? 4.r : 16.r),
        ),
        boxShadow: mine || isDark
            ? null
            : const [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSender && _senderLabel(context).isNotEmpty) ...[
            Text(
              _senderLabel(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: senderColor,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 3.h),
          ],
          Text(
            message.text,
            style: TextStyle(color: onBubble, fontSize: 14.sp, height: 1.3),
          ),
          SizedBox(height: 3.h),
          Align(
            alignment: Alignment.bottomRight,
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.isPending ? l10n.chatSending : time,
                  style: TextStyle(color: metaColor, fontSize: 10.5.sp),
                ),
                if (mine) ...[
                  SizedBox(width: 4.w),
                  Icon(
                    message.isPending
                        ? Icons.schedule_rounded
                        : message.isFailed
                        ? Icons.error_outline_rounded
                        : Icons.done_rounded,
                    size: 13.r,
                    color: metaColor,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: showSender || mine ? 6.h : 2.h),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          GestureDetector(onTap: onRetry, child: bubble),
          if (message.isFailed)
            GestureDetector(
              onTap: onRetry,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.only(top: 4.h, right: 4.w, bottom: 2.h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      size: 14.r,
                      color: AppColors.error,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      l10n.chatNotSentRetry,
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NewMessagesPill extends StatelessWidget {
  final VoidCallback onTap;
  const _NewMessagesPill({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      elevation: 3,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.arrow_downward_rounded,
                color: Colors.white,
                size: 16.r,
              ),
              SizedBox(width: 6.w),
              Text(
                context.l10n.chatNewMessages,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClosedNote extends StatelessWidget {
  final bool isDark;
  final Color secondary;
  const _ClosedNote({required this.isDark, required this.secondary});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline_rounded, size: 16.r, color: secondary),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              context.l10n.chatClosedNote,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: secondary,
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Delivered/completed orders: the thread is kept as read-only history (same as
/// the web "Chat History" panel).
class _CompletedNote extends StatelessWidget {
  final bool isDark;
  const _CompletedNote({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: isDark ? 0.18 : 0.1),
        border: Border(
          top: BorderSide(color: AppColors.success.withValues(alpha: 0.35)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 16.r,
            color: AppColors.success,
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              context.l10n.chatCompletedReadOnly,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.success,
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final ChatPeer peer;
  final Color textColor;
  final Color secondary;
  const _EmptyView({
    required this.peer,
    required this.textColor,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72.r,
                    height: 72.r,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.forum_outlined,
                      color: AppColors.primary,
                      size: 34.r,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    context.l10n.chatEmptyTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    peer == ChatPeer.driver
                        ? context.l10n.chatEmptyBodyPartner
                        : context.l10n.chatEmptyBodyRestaurant,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: secondary,
                      fontSize: 13.sp,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    context.l10n.chatHistoryHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: secondary, fontSize: 11.5.sp),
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

class _ErrorView extends StatelessWidget {
  final String message;
  final Color secondary;
  final Color textColor;
  final VoidCallback? onRetry;
  const _ErrorView({
    required this.message,
    required this.secondary,
    required this.textColor,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    onRetry == null
                        ? Icons.lock_outline_rounded
                        : Icons.cloud_off_rounded,
                    size: 40.r,
                    color: secondary,
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: textColor, fontSize: 14.sp),
                  ),
                  if (onRetry != null) ...[
                    SizedBox(height: 12.h),
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(context.l10n.retry),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
