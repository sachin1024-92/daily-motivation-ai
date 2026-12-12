import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/config/brand.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/providers/app_info_provider.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/services/pro_store.dart';

/// Explains Momentum Pro, and sells or restores it.
class ProScreen extends ConsumerStatefulWidget {
  const ProScreen({super.key});

  @override
  ConsumerState<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends ConsumerState<ProScreen> {
  bool _busy = false;

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _buy(ProOffer offer) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final opened = await ref.read(proStoreProvider).buy(offer.id);
    if (!mounted) return;
    setState(() => _busy = false);
    // Success arrives through proProvider once Google Play confirms it.
    if (!opened) _say(l10n.proPurchaseFailed);
  }

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final owned = await ref.read(proProvider.notifier).refresh();
    if (!mounted) return;
    setState(() => _busy = false);
    if (owned == null) {
      _say(l10n.proRestoreFailed);
    } else if (!owned) {
      _say(l10n.proRestoreNone);
    }
  }

  Future<void> _open(String url) async {
    final l10n = AppLocalizations.of(context);
    bool opened;
    try {
      opened = await ref.read(linkOpenerProvider)(Uri.parse(url));
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) _say(l10n.linkFailed(url));
  }

  String _price(ProOffer offer, AppLocalizations l10n) =>
      switch (offer.billingPeriod) {
        'P1M' => l10n.proPerMonth(offer.price),
        'P1Y' => l10n.proPerYear(offer.price),
        'P1W' => l10n.proPerWeek(offer.price),
        _ => offer.price,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isPro = ref.watch(proProvider);
    final offers = ref.watch(proOffersProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(Brand.proName)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(Icons.workspace_premium_rounded, size: 64, color: colors.primary),
          const SizedBox(height: 12),
          Text(isPro ? l10n.proThanks : l10n.proHeadline,
              textAlign: TextAlign.center, style: textTheme.headlineSmall),
          const SizedBox(height: 20),
          for (final benefit in [
            l10n.proBenefitNoAds,
            l10n.proBenefitCoach,
            l10n.proBenefitSupport,
          ])
            ListTile(
              dense: true,
              leading: Icon(Icons.check_circle_rounded, color: colors.primary),
              title: Text(benefit, style: textTheme.bodyLarge),
            ),
          const SizedBox(height: 16),
          if (isPro)
            OutlinedButton(
              onPressed: () => _open(Brand.manageSubscriptionUrl),
              child: Text(l10n.proManage),
            )
          else ...[
            ...offers.when(
              loading: () => const [
                Center(
                    child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                )),
              ],
              error: (_, _) => [_Unavailable(l10n.proUnavailable)],
              data: (plans) => plans.isEmpty
                  ? [_Unavailable(l10n.proUnavailable)]
                  : [
                      for (final offer in plans)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: FilledButton(
                            onPressed: _busy ? null : () => _buy(offer),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                children: [
                                  Text(l10n.proSubscribe),
                                  Text(_price(offer, l10n),
                                      style: textTheme.bodySmall
                                          ?.copyWith(color: colors.onPrimary)),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
            ),
            TextButton(
              onPressed: _busy ? null : _restore,
              child: Text(l10n.proRestore),
            ),
          ],
          const SizedBox(height: 16),
          Text(l10n.proDisclosure,
              textAlign: TextAlign.center,
              style:
                  textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: () => _open(Brand.privacyUrl),
                child: Text(l10n.settingsPrivacy),
              ),
              TextButton(
                onPressed: () => _open(Brand.termsUrl),
                child: Text(l10n.settingsTerms),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(message, textAlign: TextAlign.center),
    );
  }
}
