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
      ));
      _isLoading = false;
    });
    _scrollToNewest();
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
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.82),
                    decoration: BoxDecoration(
                      color: isUser
                          ? colors.primaryContainer
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SelectableText(msg.text),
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
