import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/data/datasources/chat_remote_datasource.dart';
import 'package:food_user_application/src/data/models/chat_model.dart';
import 'package:food_user_application/src/presentation/orders/viewmodels/order_conversations_viewmodel.dart';

Map<String, dynamic> _payload({
  String id = '665f1c2e9b1d4a0012345678',
  String role = 'restaurant',
  String text = 'Your food is being prepared',
  String createdAt = '2026-12-08T10:00:00.000Z',
}) => {
  '_id': id,
  'orderId': '665f1c2e9b1d4a00aaaaaaaa',
  'orderRef': 'FOD-1234',
  'senderRole': role,
  'senderId': '665f1c2e9b1d4a00bbbbbbbb',
  'senderName': ' Spice Hub ',
  'text': text,
  'createdAt': createdAt,
};

OrderChatMessage _local(String text, {String clientId = 'local-0'}) =>
    OrderChatMessage(
      clientId: clientId,
      senderRole: OrderChat.roleUser,
      text: text,
      createdAt: DateTime.now(),
      delivery: ChatDeliveryState.pending,
    );

void main() {
  group('history body', () {
    final msg = {
      '_id': 'm1',
      'orderId': 'o1',
      'senderRole': 'restaurant',
      'text': 'Hi',
      'createdAt': '2026-12-08T10:00:00.000Z',
    };
    test('live server string reply is an empty history, not an error', () {
      expect(ChatRemoteDataSource.parseHistory('Chat loaded'), isEmpty);
    });
    test('reads {messages}, nested data and a bare list', () {
      expect(
        ChatRemoteDataSource.parseHistory({
          'messages': [msg],
        }).length,
        1,
      );
      expect(
        ChatRemoteDataSource.parseHistory({
          'data': {
            'messages': [msg],
          },
        }).length,
        1,
      );
      expect(ChatRemoteDataSource.parseHistory([msg]).length, 1);
      expect(ChatRemoteDataSource.parseHistory(null), isEmpty);
    });
  });
  group('OrderChatMessage parsing', () {
    test('parses the backend message shape', () {
      final m = OrderChatMessage.tryParse(_payload())!;
      expect(m.id, '665f1c2e9b1d4a0012345678');
      expect(m.orderId, '665f1c2e9b1d4a00aaaaaaaa');
      expect(m.orderRef, 'FOD-1234');
      expect(m.senderName, 'Spice Hub');
      expect(m.isRestaurant, isTrue);
      expect(m.isMine, isFalse);
      expect(m.delivery, ChatDeliveryState.sent);
      expect(m.createdAt, DateTime.utc(2026, 12, 8, 10));
    });

    test('accepts {\$oid} ids and upper-case roles', () {
      final m = OrderChatMessage.tryParse({
        ..._payload(role: 'DRIVER'),
        '_id': {r'$oid': 'abc123'},
      })!;
      expect(m.id, 'abc123');
      expect(m.isDriver, isTrue);
    });

    test('rejects junk payloads', () {
      expect(OrderChatMessage.tryParse(null), isNull);
      expect(OrderChatMessage.tryParse('hello'), isNull);
      expect(OrderChatMessage.tryParse({'text': 'no id'}), isNull);
      expect(OrderChatMessage.tryParse(_payload(text: '   ')), isNull);
    });

    test('belongsTo matches by Mongo id or human code', () {
      final m = OrderChatMessage.tryParse(_payload())!;
      expect(OrderChat.belongsTo(m, ['665f1c2e9b1d4a00aaaaaaaa']), isTrue);
      expect(OrderChat.belongsTo(m, ['', 'FOD-1234']), isTrue);
      expect(OrderChat.belongsTo(m, ['FOD-9999', '']), isFalse);
    });
  });

  group('merge / de-dupe', () {
    test('same _id twice is ignored', () {
      final m = OrderChatMessage.tryParse(_payload())!;
      final once = OrderChat.merge(const [], m);
      final twice = OrderChat.merge(once, m);
      expect(twice, hasLength(1));
      expect(identical(once, twice), isTrue);
    });

    test('own echo replaces the matching pending bubble', () {
      final pending = _local('On my way down');
      final echo = OrderChatMessage.tryParse(
        _payload(id: 'srv1', role: 'user', text: 'On my way down'),
      )!;
      final merged = OrderChat.merge([pending], echo);
      expect(merged, hasLength(1));
      expect(merged.single.id, 'srv1');
      expect(merged.single.isLocal, isFalse);
      expect(merged.single.isPending, isFalse);
    });

    test('a late echo also resolves a bubble already marked failed', () {
      final failed = _local('Hi').copyWith(delivery: ChatDeliveryState.failed);
      final echo = OrderChatMessage.tryParse(
        _payload(id: 'srv2', role: 'user', text: 'Hi'),
      )!;
      final merged = OrderChat.merge([failed], echo);
      expect(merged.single.id, 'srv2');
    });

    test('echo of a different text does not replace a pending bubble', () {
      final pending = _local('First');
      final echo = OrderChatMessage.tryParse(
        _payload(id: 'srv3', role: 'user', text: 'Second'),
      )!;
      final merged = OrderChat.merge([pending], echo);
      expect(merged, hasLength(2));
      expect(merged.where((m) => m.isPending), hasLength(1));
    });

    test('identical texts resolve oldest pending first', () {
      final a = _local('ok', clientId: 'local-a');
      final b = _local('ok', clientId: 'local-b');
      final echo = OrderChatMessage.tryParse(
        _payload(id: 'srv4', role: 'user', text: 'ok'),
      )!;
      final merged = OrderChat.merge([a, b], echo);
      expect(merged.map((m) => m.clientId), contains('local-b'));
      expect(merged.map((m) => m.clientId), isNot(contains('local-a')));
    });

    test('restaurant message with same text as a pending one is appended', () {
      final pending = _local('ok');
      final other = OrderChatMessage.tryParse(
        _payload(id: 'srv5', role: 'restaurant', text: 'ok'),
      )!;
      expect(OrderChat.merge([pending], other), hasLength(2));
    });

    test('mergeAll sorts history by createdAt and de-dupes', () {
      final early = OrderChatMessage.tryParse(
        _payload(id: 'e', createdAt: '2026-12-08T09:00:00.000Z'),
      )!;
      final late = OrderChatMessage.tryParse(
        _payload(id: 'l', createdAt: '2026-12-08T11:00:00.000Z'),
      )!;
      final merged = OrderChat.mergeAll([late], [early, late]);
      expect(merged.map((m) => m.id), ['e', 'l']);
    });
  });

  group('active-status gate', () {
    test('open only for the backend ACTIVE_ORDER_STATUSES', () {
      for (final s in [
        'placed',
        'created',
        'cod_pending',
        'confirmed',
        'preparing',
        'ready_for_pickup',
        'picked_up',
      ]) {
        expect(OrderChat.isOpenFor(s), isTrue, reason: s);
      }
      for (final s in [
        'delivered',
        'cancelled_by_user',
        'cancelled_by_restaurant',
        'cancelled_by_admin',
        'completed',
        '',
        null,
      ]) {
        expect(OrderChat.isOpenFor(s), isFalse, reason: '$s');
      }
    });

    test('delivered/completed are read-only history, cancelled is not', () {
      expect(OrderChat.isCompletedStatus('delivered'), isTrue);
      expect(OrderChat.isCompletedStatus('completed'), isTrue);
      for (final s in [
        'placed',
        'picked_up',
        'cancelled_by_user',
        'cancelled_by_restaurant',
        '',
        null,
      ]) {
        expect(OrderChat.isCompletedStatus(s), isFalse, reason: '$s');
      }
    });

    test('normalize trims and caps at 500 chars', () {
      expect(OrderChat.normalize('  hi  '), 'hi');
      expect(OrderChat.normalize('x' * 600), hasLength(OrderChat.maxLength));
      expect(OrderChat.normalize('   '), isEmpty);
    });
  });

  group('two conversations (restaurant / delivery partner)', () {
    OrderChatMessage msg(
      String id,
      String role, {
      String text = 'hi',
      String? to,
      String? recipientRole,
    }) => OrderChatMessage.tryParse({
      ..._payload(id: id, role: role, text: text),
      'to': ?to,
      'recipientRole': ?recipientRole,
    })!;

    test('peer messages go to their own thread only', () {
      expect(OrderChat.threadOf(msg('a', 'restaurant')), ChatPeer.restaurant);
      expect(OrderChat.threadOf(msg('b', 'driver')), ChatPeer.driver);
      expect(OrderChat.threadOf(msg('c', 'admin')), isNull);
    });

    test('own message: server recipientRole / to wins', () {
      expect(
        OrderChat.threadOf(
          msg('a', 'user', recipientRole: 'driver'),
          ownTargets: {'a': ChatPeer.restaurant},
        ),
        ChatPeer.driver,
      );
      expect(
        OrderChat.threadOf(msg('b', 'user', to: 'driver')),
        ChatPeer.driver,
      );
      expect(
        OrderChat.threadOf(msg('c', 'user', to: 'RESTAURANT')),
        ChatPeer.restaurant,
      );
    });

    test('own message: remembered target, else restaurant by default', () {
      final m = msg('a', 'user');
      expect(
        OrderChat.threadOf(m, ownTargets: {'a': ChatPeer.driver}),
        ChatPeer.driver,
      );
      expect(OrderChat.threadOf(m), OrderChat.defaultOwnThread);
      expect(OrderChat.defaultOwnThread, ChatPeer.restaurant);
    });

    test('thread() never mixes the restaurant and the driver', () {
      final all = [
        msg('r1', 'restaurant'),
        msg('d1', 'driver'),
        msg('u1', 'user'),
        msg('u2', 'user'),
        msg('u3', 'user', to: 'driver'),
      ];
      final targets = {'u2': ChatPeer.driver};
      expect(
        OrderChat.thread(
          all,
          ChatPeer.restaurant,
          ownTargets: targets,
        ).map((m) => m.id),
        ['r1', 'u1'],
      );
      expect(
        OrderChat.thread(
          all,
          ChatPeer.driver,
          ownTargets: targets,
        ).map((m) => m.id),
        ['d1', 'u2', 'u3'],
      );
    });

    test('local bubble keeps its target; echo inherits it', () {
      final pending = OrderChatMessage(
        clientId: 'local-0',
        senderRole: OrderChat.roleUser,
        text: 'Gate 2',
        createdAt: DateTime.now(),
        recipientRole: ChatPeer.driver.role,
        delivery: ChatDeliveryState.pending,
      );
      expect(OrderChat.threadOf(pending), ChatPeer.driver);
      final merged = OrderChat.merge([
        pending,
      ], msg('srv', 'user', text: 'Gate 2'));
      expect(merged.single.id, 'srv');
      expect(merged.single.recipientRole, 'driver');
      expect(OrderChat.threadOf(merged.single), ChatPeer.driver);
      expect(OrderChat.learnTargets(merged, const {}), {
        'srv': ChatPeer.driver,
      });
      expect(OrderChat.learnTargets(merged, {'srv': ChatPeer.driver}), isEmpty);
    });

    test('echo with an explicit target resolves the matching bubble', () {
      OrderChatMessage local(String id, ChatPeer peer) => OrderChatMessage(
        clientId: id,
        senderRole: OrderChat.roleUser,
        text: 'ok',
        createdAt: DateTime.now(),
        recipientRole: peer.role,
        delivery: ChatDeliveryState.pending,
      );
      final merged = OrderChat.merge([
        local('local-r', ChatPeer.restaurant),
        local('local-d', ChatPeer.driver),
      ], msg('srv', 'user', text: 'ok', recipientRole: 'driver'));
      expect(merged.map((m) => m.clientId), contains('local-r'));
      expect(merged.map((m) => m.clientId), isNot(contains('local-d')));
    });

    test('unread badges count only that peer\'s messages', () {
      const order = '665f1c2e9b1d4a00aaaaaaaa';
      final r = msg('r', 'restaurant');
      final d = msg('d', 'driver');
      final u = msg('u', 'user', to: 'driver');
      expect(OrderChat.countsAsUnread(r, order, ChatPeer.restaurant), isTrue);
      expect(OrderChat.countsAsUnread(r, order, ChatPeer.driver), isFalse);
      expect(OrderChat.countsAsUnread(d, order, ChatPeer.driver), isTrue);
      expect(OrderChat.countsAsUnread(d, order, ChatPeer.restaurant), isFalse);
      expect(OrderChat.countsAsUnread(u, order, ChatPeer.driver), isFalse);
      expect(OrderChat.countsAsUnread(d, 'other', ChatPeer.driver), isFalse);
    });

    test('persisted targets round-trip and expire after 7 days', () {
      final now = DateTime(2026, 12, 8, 12);
      final fresh = now
          .subtract(const Duration(days: 6))
          .millisecondsSinceEpoch;
      final stale = now
          .subtract(const Duration(days: 8))
          .millisecondsSinceEpoch;
      final decoded = OrderChat.decodeOwnTargets({
        'a': {'p': 'driver', 't': fresh},
        'b': {'p': 'restaurant', 't': stale},
        'c': {'p': 'admin', 't': fresh},
        'd': 'junk',
      }, now);
      expect(decoded.keys, ['a']);
      expect(decoded['a']!.peer, ChatPeer.driver);
      final again = OrderChat.decodeOwnTargets(
        OrderChat.encodeOwnTargets(decoded),
        now,
      );
      expect(again['a']!.peer, ChatPeer.driver);
      expect(again['a']!.savedAtMs, fresh);
      expect(OrderChat.decodeOwnTargets('nope', now), isEmpty);
    });

    test('order conversations split per peer', () {
      final split = OrderConversations.split([
        msg('r1', 'restaurant'),
        msg('d1', 'driver'),
        msg('u1', 'user'),
      ]);
      expect(split.restaurant.map((m) => m.id), ['r1', 'u1']);
      expect(split.driver.map((m) => m.id), ['d1']);
    });
  });
}
