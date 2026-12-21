import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../app/providers.dart';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import '../../core/network/api_client.dart';
import '../../core/pagination/page.dart' hide Page;
import '../../core/widgets/paged_selector.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import '../places/organization_screen.dart' show requestId;
import '../places/place_widgets.dart';
import 'operations_repository.dart';

import 'operation_widgets.dart';

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key, this.placeId, this.code});
  final int? placeId;
  final String? code;
  @override
  ConsumerState<CheckInScreen> createState() => _CheckInState();
}

class _CheckInState extends ConsumerState<CheckInScreen> {
  final code = TextEditingController();
  final scanner = MobileScannerController(
    autoStart: false,
    formats: const [BarcodeFormat.qrCode],
  );
  OwnerPlace? place;
  Json? result;
  Object? error;
  bool busy = false, camera = false, admitted = false, manual = false;
  String key = requestId();
  VoidCallback? finishNative;
  @override
  void initState() {
    super.initState();
    code.text = widget.code ?? '';
    if (widget.placeId != null) unawaited(initial());
  }

  Future<void> initial() async {
    try {
      final page = await ref
          .read(operationsProvider)
          .places(
            PageQuery(perPage: 1, filters: {'place_id': '${widget.placeId}'}),
            'checkins.manage',
          );
      if (!mounted) return;
      setState(() {
        place = page.items.firstOrNull;
        manual = true;
      });
      if (place != null && code.text.isNotEmpty) await resolve();
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  void dispose() {
    finishNative?.call();
    code.dispose();
    unawaited(scanner.dispose());
    super.dispose();
  }

  Future<void> choosePlace() async {
    final selected = await showPagedSelector<OwnerPlace>(
      context,
      title: context.l10n.checkInSelectPlace,
      loadPage: (q) =>
          ref.read(operationsProvider).places(q, 'checkins.manage'),
      idOf: (p) => p.id,
      labelOf: (p) => '${p.name} · ${p.city}',
    );
    if (selected != null && mounted) {
      setState(() {
        place = selected;
        result = null;
        admitted = false;
        key = requestId();
      });
    }
  }

  Future<void> startCamera() async {
    if (place == null) await choosePlace();
    if (!mounted || place == null) return;
    finishNative ??= ref.read(ownerContextProvider).deferNativeResume();
    setState(() {
      camera = true;
      manual = false;
      error = null;
    });
    try {
      await scanner.start();
    } catch (e) {
      if (mounted) {
        setState(() {
          camera = false;
          manual = true;
        });
      }
    }
  }

  Future<void> resolve() async {
    if (busy || code.text.trim().isEmpty) return;
    if (place == null) await choosePlace();
    if (place == null || !mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      result = null;
      admitted = false;
      error = null;
    });
    try {
      final data = await ref
          .read(operationsProvider)
          .resolve(place!.id, code.text.trim());
      if (mounted) {
        setState(() {
          result = data;
          key = requestId();
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> confirm() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await ref
          .read(operationsProvider)
          .checkIn(place!.id, code.text.trim(), key);
      if (mounted) {
        setState(() {
          admitted = true;
          result = {
            ...result!,
            'booking': {
              ...jsonObject(result!['booking']),
              if (response.containsKey('remaining_sessions'))
                'remaining_sessions': response['remaining_sessions'],
            },
          };
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          if (e is ApiFailure && [403, 404].contains(e.statusCode)) {
            result = null;
          }
        });
        if (e is ApiFailure && e.statusCode == 409) {
          try {
            final current = await ref
                .read(operationsProvider)
                .resolve(place!.id, code.text.trim());
            if (mounted) {
              setState(() {
                result = current;
                error = null;
              });
            }
          } catch (_) {
            /* Keep the original failure and retry key. */
          }
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String blockedReason(String? reason) => switch (reason) {
    'unpaid' => context.l10n.checkInUnpaid,
    'not_started' => context.l10n.checkInEarly,
    'already_checked_in' => context.l10n.checkInUsed,
    'exhausted' => context.l10n.checkInExhausted,
    _ => context.l10n.checkInInvalid,
  };
  @override
  Widget build(BuildContext context) {
    final booking = result == null
        ? null
        : OperationalBooking.fromJson(jsonObject(result!['booking']));
    return PlacePage(
      title: admitted
          ? context.l10n.checkInSaved
          : result != null
          ? context.l10n.bookingFound
          : context.l10n.scanBookingTitle,
      subtitle: result == null
          ? context.l10n.scanBookingSubtitle
          : context.l10n.reviewBeforeCheckIn,
      footer: result == null
          ? FilledButton(
              onPressed: busy ? null : () => setState(() => manual = true),
              child: Text(context.l10n.manualCode),
            )
          : admitted
          ? FilledButton(
              onPressed: () => setState(() {
                result = null;
                code.clear();
                admitted = false;
                manual = true;
              }),
              child: Text(context.l10n.scanAnother),
            )
          : FilledButton(
              onPressed: busy || result!['eligible'] != true ? null : confirm,
              child: Text(
                busy ? context.l10n.loading : context.l10n.confirmCheckIn,
              ),
            ),
      child: FormScrollView(
        children: [
          OwnerMenuRow(
            title: place?.name ?? context.l10n.checkInSelectPlace,
            onTap: busy ? null : choosePlace,
          ),
          const SizedBox(height: 12),
          if (booking == null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                height: 330,
                child: camera
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            controller: scanner,
                            errorBuilder: (context, error) => ColoredBox(
                              color: AppColors.ink,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    context.l10n.cameraUnavailable,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                            onDetect: (capture) async {
                              if (busy || !camera) return;
                              final found = capture.barcodes
                                  .map((b) => b.rawValue)
                                  .whereType<String>()
                                  .where((s) => s.isNotEmpty && s.length <= 200)
                                  .firstOrNull;
                              if (found == null) return;
                              setState(() {
                                camera = false;
                                code.text = found;
                                manual = true;
                              });
                              await scanner.stop();
                              await resolve();
                            },
                          ),
                          IgnorePointer(
                            child: Center(
                              child: Container(
                                width: 230,
                                height: 230,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.lime,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : ColoredBox(
                        color: AppColors.ink,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 210,
                                height: 210,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.lime,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: const Center(
                                  child: Divider(
                                    color: AppColors.lime,
                                    indent: 16,
                                    endIndent: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                context.l10n.scanFrameHint,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            OwnerSurface(
              radius: 20,
              border: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.checkBeforeArrival,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.checkBeforeArrivalBody,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: busy ? null : startCamera,
              child: Text(context.l10n.startCamera),
            ),
            if (manual) ...[
              const SizedBox(height: 16),
              OwnerFieldLabel(
                label: context.l10n.bookingCode,
                child: TextField(
                  key: const Key('checkin-code'),
                  controller: code,
                  enabled: !busy,
                  maxLength: 200,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(counterText: ''),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: busy ? null : resolve,
                child: Text(context.l10n.findBooking),
              ),
            ],
          ] else ...[
            OwnerSurface(
              color: result!['eligible'] == true || admitted
                  ? AppColors.soft
                  : Colors.white,
              border: false,
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    admitted
                        ? context.l10n.checkInSaved
                        : result!['eligible'] == true
                        ? context.l10n.bookingFound
                        : blockedReason(result!['reason'] as String?),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    booking.customerName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    booking.reference,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (!admitted &&
                (booking.allows('collect_payment') || booking.canConfirm))
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        await context.push('/bookings/${booking.id}');
                        if (mounted) await resolve();
                      },
                child: Text(
                  booking.canConfirm
                      ? context.l10n.confirmBooking
                      : context.l10n.collectPaymentAction,
                ),
              ),
            if (booking.paymentNeedsReview)
              Text(context.l10n.bookingPaymentReview),
            const SizedBox(height: 12),
            OwnerValue(label: context.l10n.places, value: booking.placeName),
            const SizedBox(height: 12),
            OwnerValue(
              label: context.l10n.bookingResource,
              value: booking.resourceName ?? booking.packageName ?? '—',
            ),
            const SizedBox(height: 16),
            if (booking.remainingSessions != null) ...[
              OwnerValue(
                label: context.l10n.sessionsRemaining,
                value: number(context, booking.remainingSessions!),
              ),
              const SizedBox(height: 12),
              if (!admitted && result!['remaining_after'] != null) ...[
                OwnerValue(
                  label: context.l10n.sessionsAfter,
                  value: number(context, result!['remaining_after'] as int),
                ),
                const SizedBox(height: 12),
              ],
            ],
            Text(
              booking.type == 'slot'
                  ? context.l10n.checkBeforeArrivalBody
                  : booking.benefitType == 'session_credits'
                  ? context.l10n.sessionEntryNote
                  : context.l10n.dailyPackageEntry,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      result = null;
                      manual = true;
                      code.clear();
                    }),
              child: Text(context.l10n.scanAnother),
            ),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                error is ApiFailure && (error as ApiFailure).statusCode == 404
                    ? context.l10n.checkInInvalid
                    : operationFailure(context, error),
                style: const TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }
}
