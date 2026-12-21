import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/memberships/booking_controller.dart';
import 'package:mudmar_app/features/memberships/checkout_controller.dart';
import 'package:mudmar_app/features/memberships/checkout_selection.dart';
import 'package:mudmar_app/features/memberships/membership.dart';
import 'package:mudmar_app/features/discovery/domain/venue.dart';
import 'package:mudmar_app/features/discovery/domain/place_details.dart';
import '../support/auth_fixture.dart';
import 'package:mudmar_app/features/profile/profile_controller.dart';

http.Response page(int id, {int last = 2}) => http.Response(
  jsonEncode({
    'data': [
      {'id': id},
    ],
    'last_page': last,
  }),
  200,
);

void main() {
  ProviderContainer app(Future<http.Response> Function(http.Request) handler) {
    final container = ProviderContainer.test(
      overrides: [
        authProvider.overrideWith(SignedInAuthController.new),
        authClientProvider.overrideWithValue(MockClient(handler)),
      ],
    );
    return container;
  }

  test(
    'loads both requests together and keeps the previous cards on refresh',
    () async {
      final list = Completer<http.Response>();
      final upcoming = Completer<http.Response>();
      final started = Completer<void>();
      final calls = <String>[];
      final container = app((request) async {
        final status = request.url.queryParameters['status']!;
        calls.add(status);
        if (calls.length == 2) started.complete();
        if (calls.length > 2) return page(2, last: 1);
        return status == 'upcoming' ? upcoming.future : list.future;
      });
      await container.read(authProvider.future);
      final bookings = bookingsProvider(Object());
      container.listen(bookings, (_, _) {});
      final controller = container.read(bookings.notifier);
      expect(container.read(bookings).initialLoading, isTrue);
      final loading = controller.load();
      await started.future;
      expect(calls, unorderedEquals(['all', 'upcoming']));
      list.complete(page(1, last: 1));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(bookings).initialLoading, isTrue);
      expect(container.read(bookings).items, isEmpty);
      upcoming.complete(http.Response('{"message":"unavailable"}', 503));
      await loading;
      expect(container.read(bookings).initialLoading, isFalse);
      expect(container.read(bookings).items.single.id, '1');
      final refreshing = controller.refresh();
      expect(container.read(bookings).initialLoading, isFalse);
      expect(container.read(bookings).items.single.id, '1');
      await refreshing;
      expect(container.read(bookings).items.single.id, '2');
    },
  );

  test(
    'session restoration does not discard the initial booking page',
    () async {
      final container = app((_) async => page(1));
      final bookings = bookingsProvider(Object());
      container.listen(bookings, (_, _) {});
      await container.read(bookings.notifier).load();
      expect(container.read(bookings).items.single.id, '1');
      expect(container.read(bookings).nextPage, 2);
    },
  );

  test(
    'filter refresh discards an old in-flight page and preserves the new filter',
    () async {
      final old = Completer<http.Response>();
      final started = Completer<void>();
      final calls = <Uri>[];
      final container = app((request) async {
        if (request.url.queryParameters['status'] == 'upcoming') return page(0);
        calls.add(request.url);
        if (request.url.queryParameters['status'] == 'all') {
          started.complete();
          return old.future;
        }
        return page(int.parse(request.url.queryParameters['page']!));
      });
      await container.read(authProvider.future);
      final bookings = bookingsProvider(Object());
      container.listen(bookings, (_, _) {});
      final controller = container.read(bookings.notifier);
      final loading = controller.load();
      await started.future;
      await controller
          .load(); // Duplicate scroll notifications must not refetch.
      expect(calls.length, 1);
      await controller.refresh('active');
      old.complete(page(99));
      await loading;
      expect(container.read(bookings).items.single.id, '1');
      await controller.load();
      expect(container.read(bookings).items.map((item) => item.id), ['1', '2']);
      expect(calls.last.queryParameters, {
        'page': '2',
        'per_page': '10',
        'status': 'active',
      });
      expect(calls.length, 3);
    },
  );

  test('page errors keep existing rows and retry the same page', () async {
    var attempts = 0;
    final pages = <String?>[];
    final container = app((request) async {
      if (request.url.queryParameters['status'] == 'upcoming') return page(0);
      pages.add(request.url.queryParameters['page']);
      attempts++;
      return attempts == 2
          ? http.Response('{"message":"retry"}', 503)
          : page(attempts, last: 2);
    });
    await container.read(authProvider.future);
    final bookings = bookingsProvider(Object());
    container.listen(bookings, (_, _) {});
    final controller = container.read(bookings.notifier);
    await controller.load();
    await controller.load();
    expect(container.read(bookings).items.single.id, '1');
    expect(container.read(bookings).error, 'retry');
    await controller.load();
    expect(pages, ['1', '2', '2']);
    expect(container.read(bookings).nextPage, isNull);
    await controller.load();
    expect(pages.length, 3);
  });

  const place = Venue(
    id: '1',
    name: 'Place',
    district: '',
    price: 100,
    rating: null,
    distance: null,
    image: '',
  );
  const selection = MembershipCheckout(
    place,
    PlacePackage(id: '2', name: 'Package', price: 100, days: 30),
  );

  test(
    'checkout locks payload across retries and blocks submissions during payment',
    () async {
      final bodies = <Map<String, dynamic>>[];
      final paymentStarted = Completer<void>();
      final payment = Completer<void>();
      final container = app((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return bodies.length == 1
            ? http.Response('{"message":"retry"}', 503)
            : http.Response('{"id":42}', 201);
      });
      await container.read(authProvider.future);
      final provider = checkoutProvider(Object());
      container.listen(provider, (_, _) {});
      final controller = container.read(provider.notifier);
      await controller.submitPackage(
        selection,
        'online',
        ' original ',
        onCreated: (_) async => fail('Failed request must not navigate'),
      );
      expect(container.read(provider).busy, isFalse);
      expect(container.read(provider).error, 'retry');
      final retry = controller.submitPackage(
        selection,
        'whatsapp',
        'changed',
        onCreated: (booking) async {
          expect(booking.id, '42');
          paymentStarted.complete();
          await payment.future;
        },
      );
      await paymentStarted.future;
      await controller.submitPackage(
        selection,
        'online',
        '',
        onCreated: (_) async => fail('Duplicate submission'),
      );
      expect(bodies.length, 2);
      expect(bodies.first, bodies.last);
      expect(bodies.first['notes'], 'original');
      expect(bodies.first['confirmation_method'], 'online');
      expect(bodies.first['expected_price_riyal'], 100);
      expect(
        bodies.first['idempotency_key'],
        matches(RegExp(r'^[0-9a-f]{48}$')),
      );
      expect(container.read(provider).busy, isTrue);
      payment.complete();
      await retry;
    },
  );

  test('distinct checkouts have distinct retry keys', () async {
    final keys = <String>[];
    final container = app((request) async {
      keys.add(jsonDecode(request.body)['idempotency_key'] as String);
      return http.Response('{"id":42}', 201);
    });
    await container.read(authProvider.future);
    for (var i = 0; i < 2; i++) {
      final provider = checkoutProvider(Object());
      container.listen(provider, (_, _) {});
      await container
          .read(provider.notifier)
          .submitPackage(
            selection,
            'pay_on_arrival',
            '',
            onCreated: (_) async {},
          );
    }
    expect(keys.toSet().length, 2);
  });

  for (final slot in [false, true]) {
    test(
      'disposed ${slot ? "slot" : "package"} checkout refreshes profile after creation',
      () async {
        final response = Completer<http.Response>();
        final started = Completer<void>();
        var profileCalls = 0;
        final container = app((request) async {
          if (request.url.path.endsWith('/profile')) {
            profileCalls++;
            return http.Response(
              jsonEncode({'bookings_count': profileCalls - 1}),
              200,
            );
          }
          started.complete();
          return response.future;
        });
        await container.read(authProvider.future);
        container.listen(profileProvider, (_, _) {});
        expect(
          (await container.read(profileProvider.future))['bookings_count'],
          0,
        );
        final provider = checkoutProvider(Object());
        final subscription = container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        Future<void> onCreated(Membership _) async =>
            fail('Disposed screen must not navigate');
        final submit = slot
            ? controller.submitSlot(
                SlotCheckout(
                  place,
                  const PlaceResource('3', 'Court', [60]),
                  PlaceSlot(
                    DateTime.utc(2030),
                    DateTime.utc(2030).add(const Duration(hours: 1)),
                    100,
                    true,
                  ),
                ),
                false,
                '',
                onCreated: onCreated,
              )
            : controller.submitPackage(
                selection,
                'online',
                '',
                onCreated: onCreated,
              );
        await started.future;
        subscription.close();
        await container.pump();
        expect(container.read(provider.exists), isFalse);
        expect(profileCalls, 1);
        response.complete(http.Response('{"id":42}', 201));
        await submit;
        expect(
          (await container.read(profileProvider.future))['bookings_count'],
          1,
        );
        expect(profileCalls, 2);
      },
    );
  }

  test(
    'failed creation after leaving checkout leaves the profile cache intact',
    () async {
      final response = Completer<http.Response>();
      final started = Completer<void>();
      var profileCalls = 0;
      final container = app((request) async {
        if (request.url.path.endsWith('/profile')) {
          profileCalls++;
          return http.Response('{"bookings_count":0}', 200);
        }
        started.complete();
        return response.future;
      });
      await container.read(authProvider.future);
      container.listen(profileProvider, (_, _) {});
      await container.read(profileProvider.future);
      final provider = checkoutProvider(Object());
      final subscription = container.listen(provider, (_, _) {});
      final submit = container
          .read(provider.notifier)
          .submitPackage(
            selection,
            'online',
            '',
            onCreated: (_) async => fail('Failed booking must not navigate'),
          );
      await started.future;
      subscription.close();
      await container.pump();
      response.complete(http.Response('{"message":"unavailable"}', 422));
      await submit;
      expect(
        (await container.read(profileProvider.future))['bookings_count'],
        0,
      );
      expect(profileCalls, 1);
    },
  );
}
