import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/classes/domain/services/class_code.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/screens/class_screen.dart';
import 'package:pfe_test/features/classes/presentation/screens/scan_class_code_screen.dart';
import 'package:pfe_test/features/classes/presentation/utils/class_texts.dart';
import 'package:pfe_test/features/classes/presentation/widgets/class_consent.dart';
import 'package:provider/provider.dart';

/// Finds a class by its code, shows what joining means, and joins it.
class JoinClassScreen extends StatefulWidget {
  const JoinClassScreen({super.key, this.code});

  /// From a link; looked up right away.
  final String? code;

  @override
  State<JoinClassScreen> createState() => _JoinClassScreenState();
}

class _JoinClassScreenState extends State<JoinClassScreen> {
  late final TextEditingController _code;
  late final TextEditingController _name;
  ClassPreview? _preview;
  String? _error;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(text: widget.code);
    _name = TextEditingController(
        text: context.read<AuthProvider>().currentUser?.name);
    if (widget.code != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _find());
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      debugPrint('JoinClassScreen - error: $e');
      _error = classErrorText(e);
    }
    if (mounted) setState(() => _isBusy = false);
  }

  void _openClass(String classId) => Navigator.pushReplacement(context,
      MaterialPageRoute(builder: (_) => ClassScreen(classId: classId)));

  Future<void> _find() => _run(() async {
        final code = classCodeIn(_code.text);
        if (code == null) {
          _error = 'Type the code of your class.';
          return;
        }
        final preview = await context.read<ClassesProvider>().preview(code);
        if (!mounted) return;
        switch (preview.status) {
          case ClassCodeStatus.joined:
            _openClass(preview.classId);
          case ClassCodeStatus.open:
            _preview = preview;
          default:
            _error = classCodeText(preview.status);
        }
      });

  Future<void> _scan() async {
    final code = await Navigator.push<String>(context,
        MaterialPageRoute(builder: (_) => const ScanClassCodeScreen()));
    if (code == null || !mounted) return;
    _code.text = code;
    await _find();
  }

  Future<void> _join() => _run(() async {
        if (_name.text.trim().isEmpty) {
          _error = 'Give the name your teacher knows you by.';
          return;
        }
        final classes = context.read<ClassesProvider>();
        final (:status, :classId) =
            await classes.join(classCodeIn(_code.text)!, _name.text);
        if (!mounted) return;
        if (status != ClassCodeStatus.joined || classId == null) {
          _error = classCodeText(status);
          return;
        }
        _openClass(classId);
        // Asks for permission, now that the student knows what it is for.
        classes.setNotifications(true).catchError((Object e) {
          debugPrint('JoinClassScreen - notifications: $e');
          return false;
        });
      });

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return PopScope(
      // Back leads from the class that was found to its code first.
      canPop: preview == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isBusy) setState(() => _preview = null);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Join a class')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (preview == null)
              ..._codeForm(context)
            else
              ..._confirm(preview),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: context.theme.textTheme.bodyMedium
                        ?.copyWith(color: AppTheme.errorColor)),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _codeForm(BuildContext context) => [
        const EmptyState(
          icon: Icons.school_outlined,
          title: 'What is the code of your class?',
          message: 'Your teacher gives it to you.',
        ),
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 3),
          decoration: const InputDecoration(hintText: 'CLASS CODE'),
          onSubmitted: (_) => _find(),
        ),
        const SizedBox(height: 16),
        GradientButton(label: 'FIND', isLoading: _isBusy, onPressed: _find),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isBusy ? null : _scan,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: const Text('Scan the QR code'),
        ),
      ];

  List<Widget> _confirm(ClassPreview preview) => [
        AppCard(
          child: Row(
            children: [
              const IconBadge(
                  icon: Icons.school_rounded, color: AppTheme.primaryColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(preview.className,
                        style: context.theme.textTheme.titleLarge),
                    Text(
                        [
                          'Teacher: ${preview.teacherName}',
                          if (preview.centreName.isNotEmpty) preview.centreName,
                          preview.language,
                        ].join('\n'),
                        style: context.theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ClassConsent(wasMember: preview.wasMember),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
              labelText: 'Your name, as your teacher knows it'),
        ),
        const SizedBox(height: 12),
        GradientButton(
            label: 'JOIN THE CLASS', isLoading: _isBusy, onPressed: _join),
        const SizedBox(height: 10),
        Text(
            'You can then be told about new missions. The settings turn this '
            'off.',
            textAlign: TextAlign.center,
            style: context.theme.textTheme.bodySmall),
      ];
}
