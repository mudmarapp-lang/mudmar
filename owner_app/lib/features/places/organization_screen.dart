import 'dart:math';
import '../../core/design/owner_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/widgets/feedback.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import 'place_widgets.dart';

String requestId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class OrganizationScreenEditor extends ConsumerStatefulWidget {
  const OrganizationScreenEditor({
    super.key,
    this.create = false,
    this.billing = false,
  });
  final bool create, billing;
  @override
  ConsumerState<OrganizationScreenEditor> createState() =>
      _OrganizationScreenEditorState();
}

class _OrganizationScreenEditorState
    extends ConsumerState<OrganizationScreenEditor>
    with EditorState<OrganizationScreenEditor> {
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  final idempotencyKey = requestId();
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      Map<String, Object?> values = {};
      final repository = ref.read(ownerRepositoryProvider);
      final organization = ref.read(ownerContextProvider).organization?.id;
      if (widget.billing) {
        values = await repository.billing(organization!);
      } else if (!widget.create) {
        final org = await repository.organization(organization!);
        values = {
          'name': org.name,
          'contact_email': org.contactEmail,
          'contact_phone': org.contactPhone,
        };
      }
      if (!mounted) return;
      final keys = widget.billing
          ? [
              'legal_name',
              'registration_number',
              'tax_number',
              'billing_address',
              'billing_email',
            ]
          : ['name', 'contact_email', 'contact_phone'];
      for (final key in keys) {
        fields[key] = TextEditingController(text: values[key] as String? ?? '');
      }
      setState(() => loading = false);
    } catch (failure) {
      if (mounted) {
        setState(() {
          error = failure;
          loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    Organization? saved;
    final workspace = ref.read(ownerContextProvider);
    final success = await saveOperation(() async {
      final data = {
        for (final entry in fields.entries) entry.key: entry.value.text.trim(),
      };
      if (widget.billing) {
        await ref
            .read(ownerRepositoryProvider)
            .saveBilling(workspace.organization!.id, data);
      } else {
        saved = await ref.read(ownerRepositoryProvider).saveOrganization({
          ...data,
          if (widget.create) 'idempotency_key': idempotencyKey,
        }, organization: widget.create ? null : workspace.organization!.id);
      }
    });
    if (success && mounted) {
      context.go('/more');
      if (saved != null) await workspace.selectOrganization(saved!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.billing
        ? context.l10n.billingDetails
        : widget.create
        ? context.l10n.newOrganization
        : context.l10n.organizationDetails;
    if (loading) {
      return PlacePage(
        title: title,
        child: StatusView(message: context.l10n.loading, loading: true),
      );
    }
    if (fields.isEmpty) {
      return PlacePage(
        title: title,
        child: StatusView(
          message: failureMessage(context, error),
          onRetry: () {
            setState(() => loading = true);
            load();
          },
        ),
      );
    }
    final labels = {
      'name': context.l10n.name,
      'contact_email': context.l10n.contactEmail,
      'contact_phone': context.l10n.contactPhone,
      'legal_name': context.l10n.legalName,
      'registration_number': context.l10n.registrationNumber,
      'tax_number': context.l10n.taxNumber,
      'billing_address': context.l10n.billingAddress,
      'billing_email': context.l10n.billingEmail,
    };
    final editable =
        !widget.billing ||
        ref
            .read(ownerContextProvider)
            .allows('billing.manage', organizationWide: true);
    return PlacePage(
      title: title,
      subtitle: widget.create
          ? context.l10n.organizationStart
          : ref.watch(ownerContextProvider).organization?.name,
      footer: editable
          ? FilledButton(
              onPressed: busy ? null : submit,
              child: Text(context.l10n.save),
            )
          : null,
      child: Form(
        key: form,
        child: FormScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (widget.billing) ...[
              Text(
                context.l10n.billingHeading,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 18),
            ],
            for (final entry in fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: OwnerFieldLabel(
                  label: labels[entry.key]!,
                  child: TextFormField(
                    key: Key(entry.key),
                    controller: entry.value,
                    enabled: editable && !busy,
                    maxLength: entry.key == 'billing_address'
                        ? 1000
                        : entry.key == 'contact_phone'
                        ? 30
                        : entry.key == 'registration_number'
                        ? 100
                        : entry.key == 'tax_number'
                        ? 50
                        : 255,
                    keyboardType: entry.key.contains('email')
                        ? TextInputType.emailAddress
                        : TextInputType.text,
                    decoration: InputDecoration(
                      counterText: '',
                      errorText: fieldError(entry.key),
                    ),
                    onChanged: (_) => changed(),
                    validator: (value) =>
                        [
                          'name',
                          'legal_name',
                          'billing_address',
                        ].contains(entry.key)
                        ? FormValidation.required(context, value)
                        : entry.key.contains('email') &&
                              value!.trim().isNotEmpty
                        ? FormValidation.email(context, value)
                        : null,
                  ),
                ),
              ),
            feedback(),
          ],
        ),
      ),
    );
  }
}
