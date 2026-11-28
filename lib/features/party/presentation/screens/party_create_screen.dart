import 'package:flutter/material.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'party_lobby_screen.dart';

class PartyCreateScreen extends StatefulWidget {
  final String username;
  const PartyCreateScreen({super.key, required this.username});

  @override
  State<PartyCreateScreen> createState() => _PartyCreateScreenState();
}

class _PartyCreateScreenState extends State<PartyCreateScreen> {
  final TextEditingController _partyNameController = TextEditingController();
  int _maxMembers = 4;
  String _difficulty = 'intermediate';
  String _gameMode = 'quiz';
  int _totalRounds = 5;
  bool isPublic = false;
  bool isStarting = false;
  @override
  void initState() {
    super.initState();
    _partyNameController.text = "${widget.username}'s party";
  }

  @override
  void dispose() {
    _partyNameController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openLobby() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PartyLobbyScreen()),
    );
  }

  /// Runs [action] with the loading indicator shown, reporting failures.
  Future<void> _busy(Future<void> Function() action) async {
    setState(() => isStarting = true);
    try {
      await action();
    } catch (e) {
      debugPrint('PartyCreate - error: $e');
      if (mounted) _showSnack('Ooops error :(');
    } finally {
      if (mounted) setState(() => isStarting = false);
    }
  }

  Future<void> _createParty(PartyProvider provider) async {
    await provider.createParty(
      name: _partyNameController.text,
      maxMembers: _maxMembers,
      difficulty: _difficulty,
      gameMode: _gameMode,
      totalRounds: _totalRounds,
      isPublic: isPublic,
    );
    if (mounted) _openLobby();
  }

  Future<void> _checkParty() async {
    final provider = Provider.of<PartyProvider>(context, listen: false);
    if (_partyNameController.text.trim().isEmpty) {
      _showSnack('Please enter a party name');
      return;
    }
    String existingPartyId = '';
    await _busy(() async {
      existingPartyId = await provider.checkExistingParty();
      if (existingPartyId.isEmpty) {
        await provider.checkExistingPartyMember();
        await _createParty(provider);
      }
    });
    if (existingPartyId.isEmpty || !mounted) return;

    final choice = await showDialog<_ExistingPartyChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("You're already hosting a party!"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, _ExistingPartyChoice.createNew),
            child: const Text('Create New'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, _ExistingPartyChoice.goToParty),
            child: const Text('Go to Party'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case _ExistingPartyChoice.goToParty:
        await _busy(() async {
          await provider.goToExistingParty(existingPartyId);
          if (mounted) _openLobby();
        });
      case _ExistingPartyChoice.createNew:
        await _busy(() async {
          await provider.leaveLobby(existingPartyId);
          await _createParty(provider);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context,listen: true);
    final isDark = themeManager.themeMode == ThemeMode.dark;
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create Party'),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Party Name',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,color: isDark ? Colors.white : Colors.black87,
                      ),
                ),
                const SizedBox(height: 10),
                TextField(
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  controller: _partyNameController,
                  decoration: InputDecoration(
                    hintText: 'Enter party name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.group),
                    filled: true,
                    fillColor: isDark ? AppTheme.cardColor :Colors.white,
                    
                  ),
                ),
                const SizedBox(height: 30),
      
                Text(
                  'Maximum Members: $_maxMembers',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                ),
                const SizedBox(height: 10),
                Slider(
                  value: _maxMembers.toDouble(),
                  min: 2,
                  max: 8,
                  divisions: 6,
                  label: _maxMembers.toString(),
                  onChanged: (value) {
                    setState(() => _maxMembers = value.toInt());
                  },
                ),
                const SizedBox(height: 30),
      
                Text(
                  'Difficulty Level',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButton<String>(
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    value: _difficulty,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: ['beginner', 'intermediate', 'advanced']
                        .map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(
                            value.toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() => _difficulty = newValue);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 30),
      
                Text(
                  'Game Mode',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButton<String>(
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    value: _gameMode,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: ['quiz', 'missions', 'mixed'].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(
                            value.toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() => _gameMode = newValue);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 30),
      
                Text(
                  'Total Rounds: $_totalRounds',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                ),
                const SizedBox(height: 10),
                Slider(
                  value: _totalRounds.toDouble(),
                  min: 3,
                  max: 10,
                  divisions: 7,
                  label: _totalRounds.toString(),
                  onChanged: (value) {
                    setState(() => _totalRounds = value.toInt());
                  },
                ),
                const SizedBox(
                  height: 10,
                ),
                SwitchListTile(
                    title: const Text("Make it public"),
                    value: isPublic,
                    onChanged: (x) {
                      setState(() {
                        isPublic = !isPublic;
                      });
                    }),
                const SizedBox(height: 40),
      
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: !isStarting ? _checkParty : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isStarting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.grey,
                          ))
                      : const Text(
                            'Create Party',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _ExistingPartyChoice { goToParty, createNew }
