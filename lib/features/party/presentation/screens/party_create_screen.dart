import 'package:flutter/material.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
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
      if (mounted) _showSnack('Something went wrong. Please try again.');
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
    var i = 0;
    Widget step(Widget child) =>
        FadeSlideIn.staggered(index: i++, child: child);
    return Scaffold(
      appBar: AppBar(title: const Text('Create Party')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: GradientButton(
            label: 'CREATE PARTY',
            icon: Icons.celebration_rounded,
            isLoading: isStarting,
            onPressed: _checkParty,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          step(TextField(
            controller: _partyNameController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Party name',
              prefixIcon: Icon(Icons.celebration_outlined),
            ),
          )),
          const SizedBox(height: 16),
          step(_Section(
            icon: Icons.people_alt_rounded,
            title: 'Players',
            trailing: _Counter(value: _maxMembers, suffix: 'max'),
            child: Slider(
              value: _maxMembers.toDouble(),
              min: 2,
              max: 8,
              divisions: 6,
              label: _maxMembers.toString(),
              onChanged: (v) => setState(() => _maxMembers = v.toInt()),
            ),
          )),
          step(_Section(
            icon: Icons.repeat_rounded,
            title: 'Rounds',
            trailing: _Counter(value: _totalRounds, suffix: 'rounds'),
            child: Slider(
              value: _totalRounds.toDouble(),
              min: 3,
              max: 10,
              divisions: 7,
              label: _totalRounds.toString(),
              onChanged: (v) => setState(() => _totalRounds = v.toInt()),
            ),
          )),
          step(_Section(
            icon: Icons.signal_cellular_alt_rounded,
            title: 'Difficulty',
            child: _ChoiceRow(
              options: const ['beginner', 'intermediate', 'advanced'],
              selected: _difficulty,
              onSelected: (v) => setState(() => _difficulty = v),
            ),
          )),
          step(_Section(
            icon: Icons.videogame_asset_outlined,
            title: 'Game mode',
            child: _ChoiceRow(
              options: const ['quiz', 'missions', 'mixed'],
              selected: _gameMode,
              onSelected: (v) => setState(() => _gameMode = v),
            ),
          )),
          step(AppCard(
            onTap: () => setState(() => isPublic = !isPublic),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: IconBadge(
                    key: ValueKey(isPublic),
                    icon: isPublic ? Icons.public_rounded : Icons.lock_rounded,
                    color: isPublic
                        ? AppTheme.successColor
                        : AppTheme.warningColor,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isPublic ? 'Public party' : 'Private party',
                          style: context.theme.textTheme.titleMedium),
                      Text(
                        isPublic
                            ? 'Anyone can find it in the public list'
                            : 'Only people with the code can join',
                        style: context.theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: isPublic,
                  onChanged: (v) => setState(() => isPublic = v),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(icon: icon, color: AppTheme.primaryColor, size: 36),
              const SizedBox(width: 12),
              Expanded(
                  child:
                      Text(title, style: context.theme.textTheme.titleMedium)),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// A number that pops when it changes.
class _Counter extends StatelessWidget {
  const _Counter({required this.value, required this.suffix});
  final int value;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (c, a) => ScaleTransition(
              scale: Tween(begin: 1.4, end: 1.0).animate(a),
              child: FadeTransition(opacity: a, child: c)),
          child: Text('$value',
              key: ValueKey(value),
              style: context.theme.textTheme.headlineSmall?.copyWith(
                  color: AppTheme.primaryColor, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 4),
        Text(suffix, style: context.theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Equal-width options; the selected one fills with the brand gradient.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Pressable(
              onTap: () => onSelected(options[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient:
                      options[i] == selected ? AppTheme.brandGradient : null,
                  color: options[i] == selected
                      ? null
                      : context.colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      options[i][0].toUpperCase() + options[i].substring(1),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: options[i] == selected
                            ? Colors.white
                            : context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

enum _ExistingPartyChoice { goToParty, createNew }
