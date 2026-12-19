import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/api.dart';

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
    } on OfflineException {
      _error = 'Could not reach the school server. Check the address and your connection.';
    } catch (e) {
      _error = 'Something went wrong: $e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
        final session = ref.read(sessionProvider);
        if (session.serverUrl.isEmpty) {
          await _chooseServer();
          if (!mounted || session.serverUrl.isEmpty) return;
        }
        final email = _email.text.trim().toLowerCase();
        if (session.changesOwner(email)) {
          final db = ref.read(dbProvider);
          final pending = await db.watchPending().first;
          final unmatched = await db.watchUnmatched().first;
          if (!mounted) return;
          if (!await confirm(context, title: 'Switch school or teacher?',
              body: 'Signing in will remove the previous account’s classes from this phone.'
                  '${pending + unmatched > 0 ? ' Unsynced changes and unmatched sheets will be lost. Sign back in to the original school first to keep them.' : ''}',
              action: 'Continue')) {
            return;
          }
        }
        await session.api().requestCode(email);
        if (!mounted) return;
        _email.text = email;
        _code.clear();
        _sent = true;
      });

  Future<void> _logIn() => _run(() async {
        final session = ref.read(sessionProvider);
        final db = ref.read(dbProvider);
        final r = await session.api().login(_email.text, _code.text.trim());
        if (r.email.toLowerCase() != _email.text.toLowerCase() || r.token.isEmpty) {
          throw const ApiException(401, 'The school returned a different account. Check the address.');
        }
        await session.loggedInAs(r, clearLocalData: db.wipe);
      });

  Future<void> _chooseServer() async {
    final session = ref.read(sessionProvider);
    final url = await _serverDialog(context, session.serverUrl);
    if (!mounted || url == null || url == session.serverUrl) return;
    await session.setServerUrl(url);
    if (!mounted) return;
    setState(() {
      _sent = false;
      _code.clear();
      _error = null;
    });
  }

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
              enabled: !_busy,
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
              readOnly: _busy,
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
              onPressed: _busy ? null : _chooseServer,
              child: Text(session.serverUrl.isEmpty ? 'Set school server' : 'School server: ${session.serverUrl}',
                  style: const TextStyle(color: Tone.muted, fontSize: 13)),
            ),
          ),
        ]),
      ),
    );
  }
}

Future<String?> _serverDialog(BuildContext context, String current) {
  final form = GlobalKey<FormState>();
  var value = current;
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('School server'),
      content: Form(key: form, child: TextFormField(
        initialValue: current,
        autofocus: true,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: const InputDecoration(hintText: 'https://school.example.com'),
        onChanged: (v) => value = v,
        validator: (v) => dashboardUrl(v ?? '') == null
            ? 'Enter the dashboard address, e.g. https://school.example.com' : null,
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
        FilledButton(onPressed: () {
          if (form.currentState!.validate()) Navigator.pop(d, dashboardUrl(value));
        }, child: const Text('Save')),
      ],
    ),
  );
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
