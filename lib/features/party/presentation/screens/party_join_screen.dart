import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:pfe_test/features/party/presentation/utils/party_ui.dart';
import 'package:provider/provider.dart';
import 'party_lobby_screen.dart';

class PartyJoinScreen extends StatefulWidget {
  const PartyJoinScreen({super.key});

  @override
  State<PartyJoinScreen> createState() => _PartyJoinScreenState();
}

class _PartyJoinScreenState extends State<PartyJoinScreen> {
  String code = "";
  bool _isLoading = false;
  final List<Party> _availableParties = [];
  StreamSubscription<EntityChange<Party>>? _subscription;

  @override
  void initState() {
    super.initState();
    _fetchParties();
    _subscribeToParties();
  }

  void _fetchParties() async {
    final partyProvider = Provider.of<PartyProvider>(context, listen: false);
    try {
      final parties = await partyProvider.fetchPublicParties();
      if (!mounted) return;
      setState(() {
        _availableParties
          ..clear()
          ..addAll(parties);
      });
    } catch (e) {
      debugPrint("Failed to fetch parties: $e");
    }
  }

  void _subscribeToParties() {
    final partyProvider = Provider.of<PartyProvider>(context, listen: false);

    _subscription = partyProvider.watchPublicParties().listen((change) {
      if (!mounted) return;
      final party = change.entity;
      setState(() {
        final index =
            _availableParties.indexWhere((p) => p.partyId == party.partyId);
        final listed = change.type != ChangeType.delete && party.isPublic;
        if (!listed) {
          if (index != -1) _availableParties.removeAt(index);
        } else if (index == -1) {
          _availableParties.add(party);
        } else {
          _availableParties[index] = party;
        }
      });
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _joinPartyWithCode() {
    if (code.replaceAll(' ', '').length < 6) {
      _showSnack('Please enter a full 6-character code');
      return;
    }
    _join(code);
  }

  void _joinPartyDirect(Party party) {
    if (party.isFull) {
      _showSnack('This party is full');
      return;
    }
    if (party.isStarted) {
      _showSnack('Party already Started');
      return;
    }
    _join(party.partyCode);
  }

  /// Joins by code and opens the lobby, or explains why it failed.
  Future<void> _join(String partyCode) async {
    if (_isLoading) return;
    final provider = Provider.of<PartyProvider>(context, listen: false);
    setState(() => _isLoading = true);
    String result;
    try {
      await provider.checkExistingPartyMember();
      result = await provider.joinParty(partyCode);
    } catch (e) {
      debugPrint('PartyJoin - error: $e');
      result = 'Connection Error';
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    const failures = {
      'Party is Full',
      'Party already Started',
      'Party not found',
      'Connection Error',
    };
    if (failures.contains(result)) {
      _showSnack(result);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PartyLobbyScreen()),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Join Party')),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            FadeSlideIn(
              child: AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const IconBadge(
                            icon: Icons.vpn_key_rounded,
                            color: AppTheme.accentColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Join with code',
                                  style: textTheme.titleMedium),
                              Text('Ask the host for the 6-character code',
                                  style: textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    PinCodeTextField(
                      appContext: context,
                      length: 6,
                      keyboardType: TextInputType.text,
                      animationType: AnimationType.scale,
                      enableActiveFill: true,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      textStyle: TextStyle(
                          color: context.colors.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800),
                      pinTheme: PinTheme(
                        shape: PinCodeFieldShape.box,
                        borderRadius: BorderRadius.circular(12),
                        fieldHeight: 50,
                        fieldWidth: 44,
                        borderWidth: 1.5,
                        inactiveColor: context.colors.outlineVariant,
                        inactiveFillColor: context.colors.surfaceContainerHigh,
                        activeColor: AppTheme.primaryColor,
                        activeFillColor:
                            AppTheme.primaryColor.withValues(alpha: 0.12),
                        selectedColor: AppTheme.accentColor,
                        selectedFillColor:
                            AppTheme.accentColor.withValues(alpha: 0.1),
                      ),
                      onChanged: (value) => setState(() => code = value),
                      onCompleted: (value) {
                        code = value;
                        _joinPartyWithCode();
                      },
                    ),
                    const SizedBox(height: 6),
                    GradientButton(
                      label: 'JOIN PARTY',
                      icon: Icons.login_rounded,
                      isLoading: _isLoading,
                      onPressed: _joinPartyWithCode,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            FadeSlideIn(
              delay: const Duration(milliseconds: 100),
              child: SectionHeader(
                'Public parties',
                trailing: Pill(
                  label: '${_availableParties.length} open',
                  icon: Icons.circle,
                  color: _availableParties.isEmpty
                      ? Colors.grey
                      : AppTheme.successColor,
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _availableParties.isEmpty
                  ? const EmptyState(
                      key: ValueKey('empty'),
                      icon: Icons.search_off_rounded,
                      title: 'No parties available right now',
                      message: 'Enter a code above or wait for a party to open',
                    )
                  : Column(
                      key: const ValueKey('list'),
                      children: [
                        for (var i = 0; i < _availableParties.length; i++)
                          FadeSlideIn.staggered(
                            key: ValueKey(_availableParties[i].partyId),
                            index: i,
                            child: partyTile(_availableParties[i]),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget partyTile(Party party) {
    final textTheme = context.theme.textTheme;
    final fill =
        party.maxMembers == 0 ? 0.0 : party.nbMembers / party.maxMembers;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.16),
                child: Text(initialOf(party.hostName),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryColor)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(party.partyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium),
                    Text('Host: ${party.hostName}', style: textTheme.bodySmall),
                  ],
                ),
              ),
              Pill(
                label: '${party.nbMembers}/${party.maxMembers}',
                icon: Icons.people_alt_rounded,
                color:
                    party.isFull ? AppTheme.errorColor : AppTheme.primaryColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fill.clamp(0.0, 1.0),
              minHeight: 5,
              color: party.isFull ? AppTheme.errorColor : AppTheme.accentColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Pill(
                  label: party.difficulty,
                  icon: Icons.signal_cellular_alt_rounded,
                  color: AppTheme.accentColor),
              const SizedBox(width: 6),
              Pill(
                  label: party.gameMode,
                  icon: Icons.videogame_asset_outlined,
                  color: AppTheme.warningColor),
              const Spacer(),
              ElevatedButton(
                onPressed: (party.isFull || _isLoading)
                    ? null
                    : () => _joinPartyDirect(party),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(88, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: Text(party.isFull ? 'Party Full' : 'Join'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
