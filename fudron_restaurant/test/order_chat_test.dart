import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/orders/domain/order_chat_message.dart';

Map<String, dynamic> _raw({
  String id = 'm1',
  String role = 'user',
  String text = 'Hello',
  String createdAt = '2026-12-08T10:00:00.000Z',
  String orderId = '665000000000000000000001',
  String senderName = 'Asha',
}) => {
  '_id': id,
  'orderId': orderId,
  'orderRef': 'FOD-ABC123',
  'senderRole': role,
  'senderId': '665000000000000000000099',
  'senderName': senderName,
  'text': text,
  'createdAt': createdAt,
};

void main() {
  group('restaurant chat thread', () {
    OrderChatMessage? m(String role, [String? to]) => OrderChatMessage.tryParse(
      {'_id': 'x', 'orderId': 'o', 'senderRole': role, 'text': 'hi', 'to': ?to},
    );
    test('rider messages are not in the restaurant chat', () {
      expect(m('driver')!.belongsToRestaurantChat, isFalse);
      expect(
        parseChatHistory({
          'messages': [
            {'_id': 'a', 'orderId': 'o', 'senderRole': 'driver', 'text': 'x'},
          ],
        }),
        isEmpty,
      );
    });
    test('customer and restaurant messages are', () {
      expect(m('user')!.belongsToRestaurantChat, isTrue);
      expect(m('restaurant')!.belongsToRestaurantChat, isTrue);
    });
    test('customer message addressed to the rider is not', () {
      expect(m('user', 'driver')!.belongsToRestaurantChat, isFalse);
      expect(m('user', 'restaurant')!.belongsToRestaurantChat, isTrue);
    });
  });
  group('parsing', () {
    test('reads a chat:message payload', () {
      final m = OrderChatMessage.tryParse(_raw())!;
      expect(m.id, 'm1');
      expect(m.orderId, '665000000000000000000001');
      expect(m.orderRef, 'FOD-ABC123');
      expect(m.senderRole, ChatSenderRole.user);
      expect(m.isMine, isFalse);
      expect(m.senderLabel, 'Customer · Asha');
      expect(m.createdAt.toUtc(), DateTime.utc(2026, 12, 8, 10));
    });

    test('labels drivers and own messages', () {
      expect(
        OrderChatMessage.tryParse(_raw(role: 'driver'))!.senderLabel,
        'Delivery partner · Asha',
      );
      expect(
        OrderChatMessage.tryParse(
          _raw(role: 'user', senderName: ''),
        )!.senderLabel,
        'Customer',
      );
      final mine = OrderChatMessage.tryParse(_raw(role: 'restaurant'))!;
      expect(mine.isMine, isTrue);
    });

    test('skips entries without id or text, and non-maps', () {
      expect(OrderChatMessage.tryParse(_raw(id: '')), isNull);
      expect(OrderChatMessage.tryParse(_raw(text: '   ')), isNull);
      expect(OrderChatMessage.tryParse('hello'), isNull);
      expect(OrderChatMessage.tryParse(null), isNull);
    });

    test('accepts an ObjectId-shaped id', () {
      final m = OrderChatMessage.tryParse({
        ..._raw(),
        '_id': {r'$oid': 'abc'},
      });
      expect(m!.id, 'abc');
    });

    test('history: {messages} envelope or bare list, oldest first', () {
      final data = {
        'messages': [
          _raw(id: 'b', createdAt: '2026-12-08T10:05:00Z'),
          _raw(id: 'a', createdAt: '2026-12-08T10:00:00Z'),
          {'junk': true},
        ],
      };
      expect(parseChatHistory(data).map((m) => m.id), ['a', 'b']);
      expect(parseChatHistory(data['messages']).map((m) => m.id), ['a', 'b']);
      expect(parseChatHistory(null), isEmpty);
      expect(parseChatHistory({'messages': 'nope'}), isEmpty);
    });

    test('belongsTo matches the Mongo id or the order code', () {
      final m = OrderChatMessage.tryParse(_raw())!;
      expect(m.belongsTo('665000000000000000000001'), isTrue);
      expect(m.belongsTo('other', orderCode: 'FOD-ABC123'), isTrue);
      expect(m.belongsTo('other', orderCode: ''), isFalse);
    });
  });

  group('de-dupe', () {
    final a = OrderChatMessage.tryParse(
      _raw(id: 'a', createdAt: '2026-12-08T10:00:00Z'),
    )!;
    final b = OrderChatMessage.tryParse(
      _raw(id: 'b', createdAt: '2026-12-08T10:01:00Z'),
    )!;

    test('an echo of a message already shown is ignored', () {
      final list = mergeChatMessages([a, b], [b]);
      expect(list.map((m) => m.id), ['a', 'b']);
      // Unchanged input comes back as is, so callers can tell nothing new.
      expect(identical(list, mergeChatMessages(list, [a])), isTrue);
    });

    test('history loaded after live messages merges in time order', () {
      final list = mergeChatMessages([b], [a, b, null]);
      expect(list.map((m) => m.id), ['a', 'b']);
    });

    test('same timestamp keeps arrival order', () {
      final c = OrderChatMessage.tryParse(
        _raw(id: 'c', createdAt: '2026-12-08T10:01:00Z'),
      )!;
      expect(mergeChatMessages([b], [c]).map((m) => m.id), ['b', 'c']);
    });
  });

  group('pending echo', () {
    OrderChatMessage echo(String text, {String role = 'restaurant'}) =>
        OrderChatMessage.tryParse(_raw(id: 'e', role: role, text: text))!;

    test('matches the oldest waiting message with the same text', () {
      final pending = [
        PendingChatMessage(localId: '1', text: 'Ready', sentAt: DateTime(0)),
        PendingChatMessage(localId: '2', text: 'Ready', sentAt: DateTime(0)),
      ];
      expect(matchPendingEcho(pending, echo('Ready')), 0);
      expect(matchPendingEcho(pending, echo('Other')), -1);
    });

    test('prefers a waiting message over a failed one, but a late echo '
        'still clears a failed one', () {
      final pending = [
        PendingChatMessage(
          localId: '1',
          text: 'Hi',
          sentAt: DateTime(0),
          failed: true,
        ),
        PendingChatMessage(localId: '2', text: 'Hi', sentAt: DateTime(0)),
      ];
      expect(matchPendingEcho(pending, echo('Hi')), 1);
      pending.removeAt(1);
      expect(matchPendingEcho(pending, echo('Hi')), 0);
    });

    test('someone else\'s message never confirms ours', () {
      final pending = [
        PendingChatMessage(localId: '1', text: 'Hi', sentAt: DateTime(0)),
      ];
      expect(matchPendingEcho(pending, echo('Hi', role: 'user')), -1);
    });

    test('text is compared as the server stores it (trimmed, cut at 500)', () {
      final long = 'x' * 600;
      final pending = [
        PendingChatMessage(localId: '1', text: long, sentAt: DateTime(0)),
      ];
      expect(matchPendingEcho(pending, echo('x' * 500)), 0);
      expect(normalizeChatText('  hi  '), 'hi');
      expect(normalizeChatText(long).length, orderChatMaxLength);
      expect(normalizeChatText('   '), isEmpty);
    });
  });

  group('active-status gate', () {
    test('open only while the server accepts messages', () {
      for (final s in [
        'placed',
        'created',
        'cod_pending',
        'confirmed',
        'preparing',
        'ready_for_pickup',
        'picked_up',
        'PREPARING',
      ]) {
        expect(isOrderChatOpen(s), isTrue, reason: s);
      }
      for (final s in [
        'delivered',
        'completed',
        'cancelled_by_user',
        'cancelled_by_restaurant',
        'scheduled',
        '',
        null,
      ]) {
        expect(isOrderChatOpen(s), isFalse, reason: '$s');
      }
    });

    test('history-only (read-only) once delivered or completed', () {
      for (final s in ['delivered', 'completed', 'DELIVERED']) {
        expect(isOrderChatHistoryOnly(s), isTrue, reason: s);
        expect(isOrderChatOpen(s), isFalse, reason: s);
      }
      for (final s in [
        'placed',
        'preparing',
        'picked_up',
        'cancelled_by_user',
        'cancelled_by_restaurant',
        '',
        null,
      ]) {
        expect(isOrderChatHistoryOnly(s), isFalse, reason: '$s');
      }
    });

    test('unread only for others\' messages while the chat is closed', () {
      final theirs = OrderChatMessage.tryParse(_raw())!;
      final mine = OrderChatMessage.tryParse(_raw(role: 'restaurant'))!;
      expect(isUnreadChatMessage(theirs, chatOpen: false), isTrue);
      expect(isUnreadChatMessage(theirs, chatOpen: true), isFalse);
      expect(isUnreadChatMessage(mine, chatOpen: false), isFalse);
    });
  });
}
