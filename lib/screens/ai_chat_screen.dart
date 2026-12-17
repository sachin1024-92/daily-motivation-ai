import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/l10n/l10n_text.dart';
import 'package:momentum/providers/on_device_ai_provider.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:momentum/services/coach_router.dart';
import 'package:momentum/services/coach_service.dart';
import 'package:momentum/services/on_device_ai.dart';

class AIChatScreen extends ConsumerStatefulWidget {
  const AIChatScreen({super.key, this.coachService, this.quota});

  /// The live coach; tests pass their own.
  final CoachService? coachService;

  /// Counts free live replies; tests pass their own.
  final CoachQuota? quota;

  @override
  ConsumerState<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends ConsumerState<AIChatScreen> {
  late final CoachService _coachService;
  late final CoachRouter _router;
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatTurn> _turns = [];
  bool _isLoading = false;

  /// How far the report of a coach reply has got, for each reply the person
  /// has reported or tried to.
  final Map<ChatTurn, _Report> _reports = {};

  @override
  void initState() {
    super.initState();
    _coachService = widget.coachService ?? CoachService();
    _router = CoachRouter(
      live: _coachService,
      onDevice: ref.read(onDeviceAiProvider),
      quota: widget.quota,
      isPro: () => ref.read(proProvider),
    );
  }

  Future<void> _sendMessage() async {
    if (_isLoading) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final strings = coachStringsFor(AppLocalizations.of(context));

    // What the label promised when the message was typed.
    final keepOnPhone = _shown == CoachEngine.onDevice;
    setState(() {
      _turns.add(
          ChatTurn(fromUser: true, text: text, onPhoneOnly: keepOnPhone));
      _isLoading = true;
    });
    _controller.clear();
    _scrollToNewest();

    final reply = await _router.reply(
      List.unmodifiable(_turns),
      strings: strings,
      keepOnPhone: keepOnPhone,
    );

    if (!mounted) return;
    setState(() {
      _turns.add(ChatTurn(
        fromUser: false,
        text: reply.text,
        // Only a model's own words go back to it as context.
        live: reply.isLive || reply.source == CoachReplySource.onDevice,
        onPhoneOnly: keepOnPhone,
        source: reply.source,
      ));
      _isLoading = false;
    });
    _scrollToNewest();
  }

  /// Asks what is wrong with [turn], a reply a model wrote, and sends the
  /// reply and the answer to the developer. Nothing the person typed is sent.
  ///
  /// The outcome is shown under the reply itself. A message at the foot of
  /// the screen would cover the box the next message is typed in.
  Future<void> _report(ChatTurn turn) async {
    bool busyOrDone() =>
        _reports[turn] == _Report.sending || _reports[turn] == _Report.sent;
    if (busyOrDone()) return;
    final language = Localizations.localeOf(context).languageCode;

    final reason = await showDialog<CoachReportReason>(
      context: context,
      builder: (context) => const _ReportDialog(),
    );
    if (reason == null || !mounted || busyOrDone()) return;

    setState(() => _reports[turn] = _Report.sending);
    final sent = await _coachService.report(
      reply: turn.text,
      reason: reason,
      onDevice: turn.source == CoachReplySource.onDevice,
      languageCode: language,
    );
    if (!mounted) return;
    setState(() => _reports[turn] = sent ? _Report.sent : _Report.failed);
  }

  /// The list is reversed, so offset 0 is the newest message.
  void _scrollToNewest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    if (widget.coachService == null) _coachService.close();
    super.dispose();
  }

  /// The engine the label on screen names, as of the last build.
  CoachEngine _shown = CoachEngine.offline;

  /// Who mainly answers, by the same rules as [CoachRouter.engine].
  CoachEngine _engine() {
    final hasModel =
        ref.watch(onDeviceAiStatusProvider) == OnDeviceAiStatus.available;
    final pro = ref.watch(proProvider);
    if (_coachService.isLive && (pro || !hasModel)) return CoachEngine.live;
    if (hasModel) return CoachEngine.onDevice;
    return CoachEngine.offline;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (chipLabel, chipIcon) = switch (_shown = _engine()) {
      CoachEngine.live => (l10n.chipLive, Icons.cloud_done_rounded),
      CoachEngine.onDevice => (l10n.chipOnDevice, Icons.smartphone_rounded),
      CoachEngine.offline => (l10n.chipOffline, Icons.cloud_off_rounded),
    };
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(chipIcon, size: 16),
              label: Text(chipLabel),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: _turns.length,
              itemBuilder: (context, index) {
                final msg = _turns[_turns.length - 1 - index];
                final isUser = msg.fromUser;
                final maxWidth = MediaQuery.sizeOf(context).width * 0.82;
                final bubble = Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(14),
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  decoration: BoxDecoration(
                    color: isUser
                        ? colors.primaryContainer
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SelectableText(msg.text),
                );
                // Only what a model wrote can be reported, and only when
                // there is a coach server to take the report.
                final reportable =
                    !isUser && msg.live && _coachService.canReport;
                final report = _reports[msg];
                final small = Theme.of(context).textTheme.bodySmall;
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: !reportable
                      ? bubble
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            bubble,
                            if (report != _Report.sent)
                              TextButton.icon(
                                onPressed: report == _Report.sending
                                    ? null
                                    : () => _report(msg),
                                style: TextButton.styleFrom(
                                  foregroundColor: colors.onSurfaceVariant,
                                ),
                                icon: const Icon(Icons.outlined_flag_rounded,
                                    size: 18),
                                label: Text(l10n.chatReport),
                              ),
                            // The outcome takes the button's place or sits
                            // under it. Each is a live region, so a screen
                            // reader says it when it appears.
                            if (report == _Report.sent)
                              _ReportOutcome(
                                maxWidth: maxWidth,
                                icon: Icons.flag_rounded,
                                text: l10n.chatReported,
                                style: small?.copyWith(
                                    color: colors.onSurfaceVariant),
                              ),
                            if (report == _Report.failed)
                              _ReportOutcome(
                                maxWidth: maxWidth,
                                text: l10n.chatReportFailed,
                                style: small?.copyWith(color: colors.error),
                              ),
                          ],
                        ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Text(
              l10n.chatDisclaimer,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.chatHint,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: _isLoading ? null : (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isLoading ? null : _sendMessage,
                  // The icon alone has no name for a screen reader.
                  tooltip: l10n.chatSend,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How far the report of one coach reply has got.
enum _Report { sending, sent, failed }

/// One line under a reply saying what became of its report.
class _ReportOutcome extends StatelessWidget {
  const _ReportOutcome({
    required this.maxWidth,
    required this.text,
    required this.style,
    this.icon,
  });

  final double maxWidth;
  final String text;
  final TextStyle? style;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: style?.color),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(text, style: style)),
          ],
        ),
      ),
    );
  }
}

/// Asks what is wrong with a coach reply. Choosing a reason sends the report.
class _ReportDialog extends StatelessWidget {
  const _ReportDialog();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SimpleDialog(
      title: Text(l10n.chatReportTitle),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(l10n.chatReportBody),
        ),
        for (final (reason, label) in [
          (CoachReportReason.offensive, l10n.chatReportOffensive),
          (CoachReportReason.harmful, l10n.chatReportHarmful),
          (CoachReportReason.wrong, l10n.chatReportWrong),
          (CoachReportReason.other, l10n.chatReportOther),
        ])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, reason),
            child: Text(label),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
          ),
        ),
      ],
    );
  }
}
