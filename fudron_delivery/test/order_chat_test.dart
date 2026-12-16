import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/chat/data/chat_repository.dart';
import 'package:food_user_application/features/chat/data/models/chat_message.dart';
import 'package:food_user_application/features/chat/domain/order_chat_rules.dart';

Map<String, dynamic> _wire({
  String id = 'm1',
  String role = 'user',
  String senderId = 'u1',
  String text = 'Hello',
  String createdAt = '2026-12-08T10:00:00.000Z',
}) => {
  '_id': id,
  'orderId': 'o1',
  'orderRef': 'FOD-1',
  'senderRole': role,
  'senderId': senderId,
  'senderName': 'Asha',
  'text': text,
  'createdAt': createdAt,
};

void main() {
  group('rider chat thread', () {
    ChatMessage? m(String role, [String? to]) => ChatMessage.tryParse({
      '_id': 'x',
      'orderId': 'o',
      'senderRole': role,
      'text': 'hi',
      'to': ?to,
    });
    test('restaurant messages are not in the rider chat', () {
      expect(m('restaurant')!.belongsToRiderChat, isFalse);
    });
    test('customer and rider messages are', () {
      expect(m('user')!.belongsToRiderChat, isTrue);
      expect(m('driver')!.belongsToRiderChat, isTrue);
    });
    test('customer message addressed to the restaurant is not', () {
      expect(m('user', 'restaurant')!.belongsToRiderChat, isFalse);
      expect(m('user', 'driver')!.belongsToRiderChat, isTrue);
    });
  });
  group('ChatMessage.tryParse', () {
    test('parses a server message', () {
      final m = ChatMessage.tryParse(_wire())!;
      expect(m.id, 'm1');
      expect(m.orderId, 'o1');
      expect(m.orderRef, 'FOD-1');
      expect(m.senderRole, 'user');
      expect(m.text, 'Hello');
      expect(m.status, ChatMessageStatus.sent);
      expect(m.createdAt.toUtc(), DateTime.utc(2026, 12, 8, 10));
      expect(m.senderLabel, 'Customer · Asha');
    });

    test('accepts object ids and upper-case roles', () {
      final m = ChatMessage.tryParse({
        ..._wire(role: 'DRIVER'),
        '_id': {r'$oid': 'abc'},
        'orderId': {'_id': 'o9'},
      })!;
      expect(m.id, 'abc');
      expect(m.orderId, 'o9');
      expect(m.isFromDriver, isTrue);
    });

    test('rejects non-messages', () {
      expect(ChatMessage.tryParse(null), isNull);
      expect(ChatMessage.tryParse('x'), isNull);
      expect(ChatMessage.tryParse({..._wire(), '_id': null}), isNull);
      expect(ChatMessage.tryParse({..._wire(), 'text': ''}), isNull);
    });

    test('isMine: driver messages from this rider only', () {
      final mine = ChatMessage.tryParse(_wire(role: 'driver', senderId: 'p1'))!;
      final other = ChatMessage.tryParse(
        _wire(role: 'driver', senderId: 'p2'),
      )!;
      final customer = ChatMessage.tryParse(_wire())!;
      expect(mine.isMine('p1'), isTrue);
      expect(other.isMine('p1'), isFalse);
      expect(customer.isMine('p1'), isFalse);
      expect(mine.isMine(null), isTrue);
    });
  });

  group('ChatRepository.parseHistory', () {
    test('reads data.messages, skipping junk', () {
      final list = ChatRepository.parseHistory({
        'success': true,
        'data': {
          'messages': [_wire(), 'junk', _wire(id: 'm2', text: 'Hi')],
        },
      });
      expect(list.map((m) => m.id), ['m1', 'm2']);
    });

    test('tolerates odd shapes', () {
      expect(ChatRepository.parseHistory(null), isEmpty);
      expect(ChatRepository.parseHistory({'data': null}), isEmpty);
      expect(
        ChatRepository.parseHistory({
          'data': [_wire()],
        }),
        hasLength(1),
      );
    });
  });

  group('ChatThread', () {
    test('de-dupes by _id', () {
      final m = ChatMessage.tryParse(_wire())!;
      final once = ChatThread.merge(const [], m);
      final twice = ChatThread.merge(once, ChatMessage.tryParse(_wire())!);
      expect(twice, same(once));
      expect(twice, hasLength(1));
    });

    test('the echo replaces the pending copy of a sent message', () {
      final pending = ChatMessage.pending(
        orderId: 'o1',
        text: 'On my way',
        senderId: 'p1',
      );
      final echo = ChatMessage.tryParse(
        _wire(id: 's1', role: 'driver', senderId: 'p1', text: 'On my way'),
      )!;
      final thread = ChatThread.merge([pending], echo);
      expect(thread, hasLength(1));
      expect(thread.single.id, 's1');
      expect(thread.single.isPending, isFalse);
    });

    test('a late echo also confirms a message marked not sent', () {
      final pending = ChatMessage.pending(
        orderId: 'o1',
        text: 'Hi',
        senderId: 'p1',
      );
      final failed = ChatThread.markFailed([pending], pending.id);
      expect(failed.single.isFailed, isTrue);
      final echo = ChatMessage.tryParse(
        _wire(id: 's1', role: 'driver', senderId: 'p1', text: 'Hi'),
      )!;
      expect(ChatThread.merge(failed, echo).single.id, 's1');
    });

    test("others' messages never replace a pending one", () {
      final pending = ChatMessage.pending(
        orderId: 'o1',
        text: 'Hi',
        senderId: 'p1',
      );
      final customer = ChatMessage.tryParse(_wire(text: 'Hi'))!;
      expect(ChatThread.merge([pending], customer), hasLength(2));
    });

    test('history merges with live and local messages without duplicates', () {
      final h1 = ChatMessage.tryParse(_wire(id: 'h1'))!;
      final h2 = ChatMessage.tryParse(_wire(id: 'h2', text: 'Where?'))!;
      final live = ChatMessage.tryParse(_wire(id: 'h2', text: 'Where?'))!;
      final newer = ChatMessage.tryParse(_wire(id: 'l1', text: 'Gate 2'))!;
      final local = ChatMessage.pending(
        orderId: 'o1',
        text: 'Coming',
        senderId: 'p1',
      );
      final merged = ChatThread.withHistory([h1, h2], [live, newer, local]);
      expect(merged.map((m) => m.id), ['h1', 'h2', 'l1', local.id]);
    });

    test('history that already stored a pending send drops the local copy', () {
      final now = DateTime.now();
      final local = ChatMessage.pending(
        orderId: 'o1',
        text: 'Coming',
        senderId: 'p1',
        now: now,
      );
      final stored = ChatMessage.tryParse(
        _wire(
          id: 's9',
          role: 'driver',
          senderId: 'p1',
          text: 'Coming',
          createdAt: now.toUtc().toIso8601String(),
        ),
      )!;
      final merged = ChatThread.withHistory([stored], [local]);
      expect(merged.map((m) => m.id), ['s9']);
    });
  });

  group('OrderChatRules', () {
    test('chat is open only for active order statuses', () {
      for (final s in const [
        'placed',
        'created',
        'cod_pending',
        'confirmed',
        'preparing',
        'ready_for_pickup',
        'picked_up',
      ]) {
        expect(OrderChatRules.isOpen(s), isTrue, reason: s);
      }
      for (final s in const [
        'scheduled',
        'delivered',
        'cancelled_by_user',
        'cancelled_by_restaurant',
        '',
      ]) {
        expect(OrderChatRules.isOpen(s), isFalse, reason: s);
      }
    });

    test('unknown status still allows chat; closed statuses do not', () {
      expect(OrderChatRules.allowsChat(''), isTrue);
      expect(OrderChatRules.allowsChat('PICKED_UP'), isTrue);
      expect(OrderChatRules.allowsChat('delivered'), isFalse);
    });

    test('delivered and completed orders offer read-only history', () {
      expect(OrderChatRules.isHistoryOnly('delivered'), isTrue);
      expect(OrderChatRules.isHistoryOnly(' Completed '), isTrue);
      expect(OrderChatRules.isHistoryOnly('picked_up'), isFalse);
      expect(OrderChatRules.isHistoryOnly('cancelled_by_user'), isFalse);
      expect(OrderChatRules.isHistoryOnly(''), isFalse);
    });

    test('normalize trims and caps at 500 characters', () {
      expect(OrderChatRules.normalize('  hi  '), 'hi');
      expect(OrderChatRules.normalize('   '), isEmpty);
      expect(OrderChatRules.normalize('a' * 600), hasLength(500));
    });
  });
}
