import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_auth/skeleton_auth.dart';
import 'package:skeleton_social_login/skeleton_social_login.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import '../l10n/l10n.dart';
import '../social_support.dart';
import 'async_view.dart';

/// `ApiError.code`s of linking that this screen words (kotlin `account`).
const _identityTaken = 'ACCOUNT.IDENTITY_TAKEN';
const _identityExists = 'ACCOUNT.IDENTITY_EXISTS';

/// Settings, "Social sign-in": which providers are linked to this account and
/// a button to link another one. The server wants a proof first, the one that
/// fits the account: the password, a code mailed to its address, or (no
/// address) a fresh sign-in with a provider that is already linked.
class SocialLinkScreen extends ConsumerStatefulWidget {
  const SocialLinkScreen({super.key});

  @override
  ConsumerState<SocialLinkScreen> createState() => _SocialLinkScreenState();
}

class _SocialLinkScreenState extends ConsumerState<SocialLinkScreen> {
  String? _busyId;
  String? _message;

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(sampleAccountProvider);
    final providers = ref.watch(availableSocialProvidersProvider).value;
    return FormPage(
      title: context.l10n.socialLinkTitle,
      children: [
        AsyncView(
          value: account,
          message: context.l10n.accountLoadFailed,
          onRetry: () => ref.invalidate(sampleAccountProvider),
          builder: (account) => providers == null || providers.isEmpty
              ? EmptyState(title: context.l10n.noSocialAvailable)
              : SettingsGroup(
                  children: [
                    for (final provider in providers)
                      if (account.methods.contains(provider.id))
                        SettingsRow(
                          label: _name(provider.id),
                          value: context.l10n.linked,
                        )
                      else
                        ListTile(
                          title: Text(_name(provider.id)),
                          trailing: Button(
                            key: ValueKey('social.link.${provider.id}'),
                            label: context.l10n.link,
                            variant: ButtonVariant.ghost,
                            onPressed: _busyId == null
                                ? () => _link(provider, account)
                                : null,
                          ),
                        ),
                  ],
                ),
        ),
        if (_message != null) ...[
          const SizedBox(height: SkeletonSpace.sm),
          Text(_message!, key: const ValueKey('social.link.message')),
        ],
        const SizedBox(height: SkeletonSpace.md),
        Button(
          label: context.l10n.back,
          variant: ButtonVariant.ghost,
          onPressed: () => context.go('/settings'),
        ),
      ],
    );
  }

  static String _name(String id) => '${id[0].toUpperCase()}${id.substring(1)}';

  Future<void> _link(SocialProvider provider, SampleAccount account) async {
    final api = ref.read(socialAuthApiProvider);
    final l = context.l10n;
    setState(() {
      _busyId = provider.id;
      _message = null;
    });
    try {
      // The proof first: the server checks it before it looks at the token.
      final proof = await _proof(account, l);
      if (proof == null) return;
      final credential = await provider.obtain(generateSocialNonce());
      await api.link(provider.id, credential, proof: proof);
      ref.invalidate(sampleAccountProvider);
      _show(l.providerLinked(_name(provider.id)));
    } on SocialCancelled {
      // The person backed out: nothing to say.
    } on ApiRequestError catch (e) {
      _show(_errorText(l, e));
    } catch (e, stackTrace) {
      _show(socialFailureText(l, SocialFailure.sdk));
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: stackTrace,
          library: 'sample',
          context: ErrorDescription('while linking ${provider.id}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  /// The proof fields of the link call; null = the person backed out.
  Future<Map<String, Object?>?> _proof(
    SampleAccount account,
    AppLocalizations l,
  ) async {
    if (account.hasPassword) {
      final password = await _ask(l.yourPassword, obscure: true);
      return password == null ? null : {'currentPassword': password};
    }
    if (account.email != null) {
      await ref
          .read(apiClientProvider)
          .value(
            '/account/reauth/confirmation',
            method: 'POST',
            decode: (json) => json,
          );
      final code = await _ask(l.codeWeEmailed);
      return code == null ? null : {'confirmationCode': code};
    }
    final reauth = await reauthWithLinkedProvider(ref);
    return reauth == null ? null : {'socialReauth': reauth};
  }

  Future<String?> _ask(String label, {bool obscure = false}) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        content: TextField(
          controller: controller,
          obscureText: obscure,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          Button(
            label: context.l10n.cancel,
            variant: ButtonVariant.ghost,
            onPressed: () => Navigator.pop(context),
          ),
          Button(
            label: context.l10n.continueAction,
            onPressed: () => Navigator.pop(context, controller.text.trim()),
          ),
        ],
      ),
    );
    controller.dispose();
    return text == null || text.isEmpty ? null : text;
  }

  void _show(String message) {
    if (mounted) setState(() => _message = message);
  }

  static String _errorText(AppLocalizations l, ApiRequestError e) =>
      switch (e.code) {
        _identityTaken => l.identityTaken,
        _identityExists => l.identityExists,
        AccountErrorCodes.currentPasswordInvalid => l.passwordWrong,
        AccountErrorCodes.codeInvalid => l.codeWrong,
        AccountErrorCodes.codeExpired => l.codeExpiredTryAgain,
        AccountErrorCodes.reauthFailed ||
        AccountErrorCodes.reauthRequired => l.cannotConfirmYou,
        _ => socialFailureText(l, socialFailureOf(e)),
      };
}
