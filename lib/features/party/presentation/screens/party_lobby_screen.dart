import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/features/party/presentation/utils/party_ui.dart';
import 'party_quiz_screen.dart';

class PartyLobbyScreen extends StatefulWidget {
  const PartyLobbyScreen({super.key});

  @override
  State<PartyLobbyScreen> createState() => _PartyLobbyScreenState();
}

class _PartyLobbyScreenState extends State<PartyLobbyScreen> {
  late final PartyProvider _provider;
  bool _isStarting = false;

  /// Last values seen on the party row.
  bool _lastStarted = false;
  String _lastGameId = '';
  bool _inGame = false;

  /// The game has started, but its questions could not be loaded.
  bool _questionsFailed = false;
  StreamSubscription<EntityChange<Party>>? _partySubscription;
  StreamSubscription<EntityChange<PartyMember>>? _membersSubscription;

  Party get _party => _provider.party;

  @override
  void initState() {
    super.initState();
    _provider = Provider.of<PartyProvider>(context, listen: false);
    _partySubscription =
        _provider.watchParty().listen(_onPartyChange, onError: _onWatchError);
    _membersSubscription = _provider
        .watchMembers()
        .listen(_onMemberChange, onError: _onWatchError);
    // Players who joined before the subscriptions opened would be missed.
    _provider.refreshMembers().catchError(
        (Object e) => debugPrint('PartyLobby - refresh failed: $e'));
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }

  void _cancelSubscriptions() {
    _partySubscription?.cancel();
    _membersSubscription?.cancel();
    _partySubscription = null;
    _membersSubscription = null;
  }

  void _onWatchError(Object error) =>
      debugPrint('PartyLobby - subscription failed: $error');

  Future<void> _onPartyChange(EntityChange<Party> change) async {
    if (change.type == ChangeType.delete) {
      if (!_provider.isLeaving && mounted) {
        _cancelSubscriptions();
        _goHome('The owner just closed the party');
      }
      return;
    }
    _provider.updateParty(change.entity);
    final Party(:isStarted, :gameId) = change.entity;
    // After a lost connection only the latest state arrives, so one game can
    // directly follow another.
    if (isStarted == _lastStarted && (!isStarted || gameId == _lastGameId)) {
      return;
    }
    _lastStarted = isStarted;
    _lastGameId = gameId;

    if (_inGame && mounted) {
      // Host chose "Play again": return from the results to the lobby.
      Navigator.popUntil(
          context, (route) => route == _lobbyRoute || route.isFirst);
      _inGame = false;
    }
    if (isStarted) {
      await _enterGame();
    } else if (_questionsFailed && mounted) {
      setState(() => _questionsFailed = false);
    }
  }

  /// This screen's route, used to pop the quiz/results back to it.
  ModalRoute<dynamic>? _lobbyRoute;

  static const _loadAttempts = 3;

  /// Loads the questions and opens the quiz. The others are already playing,
  /// so a player whose connection failed can try again.
  Future<void> _enterGame() async {
    if (_questionsFailed) setState(() => _questionsFailed = false);
    final gameId = _party.gameId;
    var questions = const <PartyQuizQuestion>[];
    for (var attempt = 1; attempt <= _loadAttempts; attempt++) {
      try {
        questions = await _provider.getQuiz();
        if (questions.isNotEmpty) break;
      } catch (e) {
        debugPrint('PartyLobby - could not load questions: $e');
      }
      if (attempt < _loadAttempts) {
        await Future<void>.delayed(_provider.pollInterval);
      }
    }
    // The host may have ended this game in the meantime.
    if (!mounted || !_party.isStarted || _party.gameId != gameId) return;
    if (questions.isEmpty) {
      setState(() => _questionsFailed = true);
      _showSnack('Could not load the quiz. Check your connection.');
      return;
    }
    _inGame = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => PartyQuizScreen(questions: questions)),
    );
  }

  void _onMemberChange(EntityChange<PartyMember> change) {
    if (!mounted) return;
    final member = change.entity;
    switch (change.type) {
      case ChangeType.create:
        _provider.addMember(member);
      case ChangeType.update:
        _provider.updateMemberReady(member.userId, member.isReady);
      case ChangeType.delete:
        _provider.deleteMemberFromLocal(member.userId);
        // Our own deletion is expected when we leave voluntarily.
        if (_provider.isLeaving) return;
        if (member.userId == _provider.currentUserId) {
          _cancelSubscriptions();
          _goHome('The owner just kicked you from the party');
        }
      case ChangeType.unknown:
        break;
    }
  }

  void _goHome([String? message]) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const DashboardScreen()),
      (route) => false,
    );
    if (message != null) _showSnack(message);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _leave() async {
    _cancelSubscriptions();
    try {
      await _provider.leaveLobby();
    } catch (e) {
      debugPrint('PartyLobby - leave failed: $e');
    }
    if (!mounted) return;
    _goHome();
  }

  Future<void> _toggleReady() async {
    try {
      await _provider.toggleReady();
    } catch (e) {
      if (mounted) _showSnack('Could not update your status. Try again.');
    }
  }

  Future<void> _kick(String userId) async {
    try {
      await _provider.kickMember(userId);
    } catch (e) {
      if (mounted) _showSnack('Could not remove this player.');
    }
  }

  Future<void> _startGame() async {
    if (!_party.canStart) {
      _showSnack('All players must be ready to start');
      return;
    }
    setState(() => _isStarting = true);
    try {
      await _provider.startParty();
    } catch (e) {
      debugPrint('PartyLobby - start failed: $e');
      if (mounted) _showSnack('Could not start the game. Please try again.');
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  void _copyPartyCode() async {
    await Clipboard.setData(ClipboardData(text: _party.partyCode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Party code copied: ${_party.partyCode}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PartyProvider>();
    _lobbyRoute ??= ModalRoute.of(context);
    final isReady = provider.partyMember.isReady;
    final isHostUser = provider.isHost;
    final textTheme = context.theme.textTheme;
    final readyCount = _party.members.where((m) => m.isReady).length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('To leave the party, tap the back arrow at the top.'),
          ),
        );
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Leave party',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _leave,
          ),
          title: const Text('Party lobby'),
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: AppCard(
                    gradient: AppTheme.brandGradient,
                    glowColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_party.partyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('Hosted by ${_party.hostName}',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8))),
                        const SizedBox(height: 14),
                        Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _copyPartyCode,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              child: Row(
                                children: [
                                  Text('CODE',
                                      style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.75),
                                          fontSize: 12,
                                          letterSpacing: 1.4,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      '${_party.partyCode.substring(0, 3)} ${_party.partyCode.substring(3, 6)}'
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        letterSpacing: 4,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.copy_rounded,
                                      color: Colors.white, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InfoChip(
                                icon: Icons.signal_cellular_alt_rounded,
                                label: _party.difficulty),
                            _InfoChip(
                                icon: Icons.repeat_rounded,
                                label: '${_party.totalRounds} rounds'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SectionHeader(
                  'Players ${_party.memberCount}/${_party.maxMembers}',
                  trailing: Pill(
                    label: '$readyCount ready',
                    icon: Icons.check_circle,
                    color: readyCount == _party.members.length &&
                            _party.members.isNotEmpty
                        ? AppTheme.successColor
                        : AppTheme.warningColor,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _party.members.isEmpty
                      ? const EmptyState(
                          icon: Icons.people_outline_rounded,
                          title: 'Waiting for players…',
                          message: 'Share the code so friends can join.',
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: _party.members.length,
                          itemBuilder: (context, index) {
                            final member = _party.members[index];
                            return FadeSlideIn.staggered(
                              key: ValueKey(member.userId),
                              index: index,
                              offset: const Offset(40, 0),
                              child: _MemberRow(
                                member: member,
                                isHost: member.userId == _party.hostId,
                                isMe: member.userId == provider.currentUserId,
                                onKick:
                                    isHostUser && member.userId != _party.hostId
                                        ? () => _kick(member.userId)
                                        : null,
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                if (_questionsFailed)
                  GradientButton(
                    label: 'TRY TO JOIN THE GAME AGAIN',
                    icon: Icons.refresh_rounded,
                    gradient: AppTheme.accentGradient,
                    onPressed: _enterGame,
                  )
                else
                  GradientButton(
                    label: isReady ? "READY! TAP TO UNDO" : 'MARK AS READY',
                    icon: isReady
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    gradient: isReady
                        ? const LinearGradient(colors: [
                            Color(0xFF16A34A),
                            AppTheme.successColor,
                          ])
                        : AppTheme.brandGradient,
                    onPressed: _toggleReady,
                  ),
                if (isHostUser && !_questionsFailed) ...[
                  const SizedBox(height: 10),
                  GradientButton(
                    label:
                        _party.canStart ? 'START GAME' : 'WAITING FOR PLAYERS',
                    icon: Icons.play_arrow_rounded,
                    gradient: AppTheme.accentGradient,
                    isLoading: _isStarting,
                    onPressed: _party.canStart ? _startGame : null,
                  ),
                ],
                if (!isHostUser)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                        'The host starts the game when everyone is ready',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.isHost,
    required this.isMe,
    this.onKick,
  });

  final PartyMember member;
  final bool isHost;
  final bool isMe;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context) {
    final minutes = member.joinedAt.difference(DateTime.now()).inMinutes.abs();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: member.isReady
            ? AppTheme.successColor.withValues(alpha: 0.08)
            : context.colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: member.isReady
              ? AppTheme.successColor.withValues(alpha: 0.5)
              : context.colors.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.18),
            child: Text(initialOf(member.username),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppTheme.primaryColor)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isMe ? '${member.username} (you)' : member.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (isHost) ...[
                      const SizedBox(width: 6),
                      const Pill(
                          label: 'HOST',
                          icon: Icons.star_rounded,
                          color: AppTheme.primaryColor),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(minutes == 0 ? 'Just joined' : 'Joined $minutes min ago',
                    style: context.theme.textTheme.bodySmall),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, a) => ScaleTransition(
                scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
                child: child),
            child: Pill(
              key: ValueKey(member.isReady),
              label: member.isReady ? 'Ready' : 'Waiting',
              icon: member.isReady
                  ? Icons.check_rounded
                  : Icons.hourglass_top_rounded,
              color: member.isReady
                  ? AppTheme.successColor
                  : AppTheme.warningColor,
            ),
          ),
          if (onKick != null)
            IconButton(
              tooltip: 'Remove player',
              onPressed: onKick,
              icon: const Icon(Icons.person_remove_outlined,
                  color: AppTheme.errorColor, size: 20),
            ),
        ],
      ),
    );
  }
}
