import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../services/sync_service.dart';

/// Email, then the 6-digit code the school's server emails. No passwords.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final _email = TextEditingController(text: ref.read(sessionProvider).email);
  final _code = TextEditingController();
  bool _sent = false, _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() step) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await step();
    } on ApiException catch (e) {
      _error = e.message;
    } on OfflineException catch (e) {
      _error = e.toString();
    } catch (e) {
      _error = 'Something went wrong: $e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
        await ref.read(sessionProvider).api().requestCode(_email.text.trim());
        _code.clear();
        _sent = true;
      });

  Future<void> _logIn() => _run(() async {
        final session = ref.read(sessionProvider);
        final r = await session.api().login(_email.text.trim(), _code.text.trim());
        final otherTeacher = await session.loggedInAs(r);
        if (otherTeacher) await ref.read(dbProvider).wipe();
        await ref.read(syncProvider.notifier).sync();
      });

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final again = session.email.isNotEmpty && !_sent;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 48, 24, 24), children: [
          const Icon(Icons.document_scanner_outlined, size: 56, color: Tone.primary),
          const SizedBox(height: 16),
          const Text('Teacher Sathi',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Scan checked answer sheets. The marks go to your school.',
              textAlign: TextAlign.center, style: TextStyle(color: Tone.muted, fontSize: 16)),
          const SizedBox(height: 32),
          if (again)
            const _Note('Please log in again. Everything you scanned is still saved on this phone.'),
          if (!_sent) ...[
            const Text('Log in with the email address your school invited.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              autofocus: _email.text.isEmpty,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email address', hintText: 'sita@gmail.com'),
              onSubmitted: (_) => _busy ? null : _sendCode(),
            ),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: _busy ? null : _sendCode,
                child: Text(_busy ? 'Sending…' : 'Email me a code')),
          ] else ...[
            Text('We emailed a 6-digit code to ${_email.text.trim()}. Type it here. It works for 10 minutes.',
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofillHints: const [AutofillHints.oneTimeCode],
              style: const TextStyle(fontSize: 28, letterSpacing: 10, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(labelText: 'Code', counterText: ''),
              onChanged: (v) {
                setState(() {});
                if (v.length == 6 && !_busy) _logIn();
              },
            ),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: _busy || _code.text.length != 6 ? null : _logIn,
                child: Text(_busy ? 'Checking…' : 'Log in')),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              TextButton(onPressed: _busy ? null : _sendCode, child: const Text('Send a new code')),
              TextButton(
                  onPressed: _busy ? null : () => setState(() => _sent = false),
                  child: const Text('Change email')),
            ]),
          ],
          if (_error != null) ...[const SizedBox(height: 16), _Note(_error!, bad: true)],
          const SizedBox(height: 32),
          const Text('No invite yet? Ask your school\'s admin to add you on the Teacher Sathi dashboard.',
              textAlign: TextAlign.center, style: TextStyle(color: Tone.muted)),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => _serverDialog(context, ref),
              child: Text('School server: ${session.serverUrl}',
                  style: const TextStyle(color: Tone.muted, fontSize: 13)),
            ),
          ),
        ]),
      ),
    );
  }
}

Future<void> _serverDialog(BuildContext context, WidgetRef ref) async {
  final session = ref.read(sessionProvider);
  final c = TextEditingController(text: session.serverUrl);
  final url = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('School server'),
      content: TextField(
        controller: c,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: const InputDecoration(hintText: 'https://school.example.com'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Save')),
      ],
    ),
  );
  c.dispose();
  if (url != null && Uri.tryParse(url.trim())?.hasScheme == true) await session.setServerUrl(url);
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.bad = false});
  final String text;
  final bool bad;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bad ? const Color(0xFFFDECEC) : const Color(0xFFEFF1FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: bad ? Tone.flag : Tone.line),
        ),
        child: Text(text, style: TextStyle(color: bad ? Tone.flag : const Color(0xFF1B2038), fontSize: 15)),
      );
}
