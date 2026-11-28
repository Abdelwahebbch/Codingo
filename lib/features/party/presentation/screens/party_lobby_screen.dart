import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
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

  /// Last `isStarted` value seen on the party row.
  bool _lastStarted = false;
  bool _inGame = false;
  StreamSubscription<EntityChange<Party>>? _partySubscription;
  StreamSubscription<EntityChange<PartyMember>>? _membersSubscription;

  Party get _party => _provider.party;

  @override
  void initState() {
    super.initState();
    _provider = Provider.of<PartyProvider>(context, listen: false);
    _partySubscription = _provider.watchParty().listen(_onPartyChange);
    _membersSubscription = _provider.watchMembers().listen(_onMemberChange);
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

  Future<void> _onPartyChange(EntityChange<Party> change) async {
    if (change.type == ChangeType.delete) {
      if (!_provider.isLeaving && mounted) {
        _cancelSubscriptions();
        _goHome('The owner just closed the party');
      }
      return;
    }
    final isStarted = change.entity.isStarted;
    if (isStarted == _lastStarted) return;
    _lastStarted = isStarted;
    _provider.setStartedLocally(isStarted);

    if (isStarted) {
      await _enterGame();
    } else if (_inGame && mounted) {
      // Host chose "Play again": return from the results to the lobby.
      Navigator.popUntil(
          context, (route) => route == _lobbyRoute || route.isFirst);
      _inGame = false;
    }
  }

  /// This screen's route, used to pop the quiz/results back to it.
  ModalRoute<dynamic>? _lobbyRoute;

  Future<void> _enterGame() async {
    List<PartyQuizQuestion> questions;
    try {
      questions = await _provider.getQuiz();
    } catch (e) {
      debugPrint('PartyLobby - could not load questions: $e');
      questions = const [];
    }
    if (questions.isEmpty) {
      // Generation failed: reset so the host can try again.
      if (_provider.isHost) {
        await _provider.partyPlayAgain().catchError((Object _) {});
        if (mounted) {
          _showSnack('Oops! Something went wrong while preparing your quiz. '
              'Please try again or later.');
        }
      }
      return;
    }
    if (!mounted) return;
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
        final hostLeft = !_provider.isHost && member.userId == _party.hostId;
        final kicked = member.userId == _provider.currentUserId;
        if (hostLeft || kicked) {
          _cancelSubscriptions();
          _goHome(hostLeft
              ? 'The owner just closed the party'
              : 'The owner just kicked you from the party');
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
      await _provider.leaveLobby(null);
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
      await _provider.requestQuizzes();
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
    final authService = context.watch<PartyProvider>();
    _lobbyRoute ??= ModalRoute.of(context);
    final isReady = authService.partyMember.isReady;
    final isHostUser = authService.isHost;
    final themeManager = Provider.of<ThemeManager>(context, listen: true);
    final isDark = themeManager.themeMode == ThemeMode.dark;
    return SafeArea(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'To leave the party, tap the back arrow in the top-left corner.'),
            ),
          );
        },
        child: Scaffold(
          body: Column(
            children: [
              Stack(
                children: [
                  Container(
                      height: 70,
                      width: double.infinity,
                      color: AppTheme.primaryColor),
                  Positioned(
                      bottom: 2,
                      left: 0,
                      right: 0,
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 3,
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                              size: 25,
                            ),
                            onPressed: _leave,
                          ),

                          const SizedBox(width: 20),

                          Text(
                            "Party Lobby",
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                          ),

                          const Spacer(),

                          Text(
                            "${_party.partyCode.substring(0, 3)} ${_party.partyCode.substring(3, 6)}",
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                          ),

                          IconButton(
                            icon: const Icon(Icons.content_copy,
                                color: Colors.white),
                            onPressed: _copyPartyCode,
                            tooltip: 'Copy party code',
                          ),
                        ],
                      ))
                ],
              ),

              Container(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _party.partyName,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.person,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Host: ${_party.hostName}',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontSize: 10,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Chip(
                          label: Text(
                              '${_party.memberCount}/${_party.maxMembers}'),
                          backgroundColor:
                              AppTheme.primaryColor.withValues(alpha: 0.2),
                        ),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(_party.difficulty),
                          backgroundColor:
                              AppTheme.accentColor.withValues(alpha: 0.2),
                        ),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(_party.gameMode),
                          backgroundColor: Colors.green.withValues(alpha: 0.2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Players (${_party.memberCount}/${_party.maxMembers})',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                      ),
                      const SizedBox(height: 15),
                      Expanded(
                        child: _party.members.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.people_outline,
                                      size: 48,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Waiting for players...',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Colors.grey[600],
                                          ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                itemCount: _party.members.length,
                                itemBuilder: (context, index) {
                                  final member = _party.members[index];
                                  final isHost = member.userId == _party.hostId;

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.cardColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: member.isReady
                                            ? Colors.green
                                                .withValues(alpha: 0.3)
                                            : Colors.grey
                                                .withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: AppTheme
                                                .primaryColor
                                                .withValues(alpha: 0.2),
                                            child: Text(
                                              initialOf(member.username),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Text(
                                                      member.username,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleSmall
                                                          ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                    ),
                                                    if (isHost)
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(left: 8),
                                                        child: Container(
                                                          decoration:
                                                              BoxDecoration(
                                                            color: AppTheme
                                                                .primaryColor
                                                                .withValues(
                                                                    alpha: 0.2),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        4),
                                                          ),
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                          child: Text(
                                                            'HOST',
                                                            style: Theme.of(
                                                                    context)
                                                                .textTheme
                                                                .labelSmall
                                                                ?.copyWith(
                                                                  color: AppTheme
                                                                      .primaryColor,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Joined ${member.joinedAt.difference(DateTime.now()).inMinutes.abs()} min ago',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Colors.grey[600],
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            decoration: BoxDecoration(
                                              color: member.isReady
                                                  ? Colors.green
                                                      .withValues(alpha: .2)
                                                  : Colors.orange
                                                      .withValues(alpha: .2),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 6,
                                            ),
                                            child: Text(
                                              member.isReady
                                                  ? '✓ Ready'
                                                  : 'Waiting',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: member.isReady
                                                    ? Colors.green
                                                    : Colors.orange,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(
                                            width: 10,
                                          ),
                                          if (isHostUser &&
                                              member.userId != _party.hostId)
                                            Container(
                                                decoration: BoxDecoration(
                                                  color: Colors.red.shade900,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: IconButton(
                                                    onPressed: () =>
                                                        _kick(member.userId),
                                                    icon: const Icon(
                                                      Icons.logout,
                                                      size: 20,
                                                    ))),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _toggleReady,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isReady ? Colors.green : AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          isReady ? '✓ Ready' : 'Mark as Ready',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (isHostUser)
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed:
                              _party.canStart && !_isStarting ? _startGame : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isStarting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ))
                              : const Text(
                                  'Start Game',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
