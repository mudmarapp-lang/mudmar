import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_app/features/auth/auth_controller.dart';
import 'package:mudmar_app/features/auth/push_notifications.dart';

import '../../support/auth_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'notification taps wait for auth and only deliver valid booking IDs',
    () async {
      const channel = EventChannel('com.mudmar.app/booking_taps');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(MethodChannel(channel.name), (
        call,
      ) async {
        calls.add(call.method);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          MethodChannel(channel.name),
          null,
        ),
      );
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(SignedInAuthController.new)],
      );
      addTearDown(container.dispose);
      final ids = <String>[];
      container.listen(
        bookingTapsProvider,
        (_, next) => next.whenData(ids.add),
      );
      expect(calls, isEmpty);
      await container.read(authProvider.future);
      await container.pump();
      expect(calls, ['listen']);
      for (final id in ['0', '../profile', '-5', '12', '43']) {
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeSuccessEnvelope(id),
          (_) {},
        );
      }
      await container.pump();
      expect(ids, ['12', '43']);
    },
  );
}
