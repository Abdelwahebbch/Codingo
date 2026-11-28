import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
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
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Join Party'),
          backgroundColor: AppTheme.primaryColor,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Join with Code',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 15),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: PinCodeTextField(
                    appContext: context,
                    length: 6,
                    keyboardType: TextInputType.text,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    textStyle: const TextStyle(color: Colors.white),
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.box,
                      borderRadius: BorderRadius.circular(8),
                      fieldHeight: 40,
                      fieldWidth: 40,
                      inactiveColor: Colors.grey,
                      activeColor: AppTheme.primaryColor,
                      selectedColor: AppTheme.primaryColor,
                    ),
                    onChanged: (value) => setState(() => code = value),
                    onCompleted: (value) {
                      code = value;
                      _joinPartyWithCode();
                    },
                  ),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _joinPartyWithCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Join Party',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white),
                          ),
                  ),
                ),
                const SizedBox(height: 40),
                Text(
                  'Available Parties',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                _availableParties.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              Icon(Icons.search_off,
                                  size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                'No parties available right now',
                                style: TextStyle(color: Colors.grey[500]),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Enter a code above or wait for a party to open',
                                style: TextStyle(
                                    color: Colors.grey[400], fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _availableParties.length,
                        itemBuilder: (context, index) =>
                            partyTile(_availableParties[index]),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget partyTile(Party party) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        party.partyName,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Host: ${party.hostName}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    '${party.nbMembers}/${party.maxMembers}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Chip(
                  label: Text(party.difficulty),
                  backgroundColor: AppTheme.accentColor.withValues(alpha: 0.2),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(party.gameMode),
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (party.isFull || _isLoading)
                    ? null
                    : () => _joinPartyDirect(party),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  party.isFull ? 'Party Full' : 'Join',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
