import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/feedback_service.dart';
import '../../services/sync_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final percent = (s.minConfidence * 100).round();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(children: [
        const _Account(),
        const Divider(height: 32),
        SwitchListTile(
            title: const Text('Beep'),
            subtitle: const Text('A different beep when a sheet needs checking'),
            value: s.beep,
            onChanged: (v) => n.set(s.copyWith(beep: v))),
        SwitchListTile(
            title: const Text('Confirm each sheet'),
            subtitle: const Text('After each scan, tap Correct or Fix. Off: sheets save by '
                'themselves and the unsure ones wait in Review.'),
            value: s.confirmEach,
            onChanged: (v) => n.set(s.copyWith(confirmEach: v))),
        SwitchListTile(
            title: const Text('Voice'),
            subtitle: const Text('Says the roll number, name and marks'),
            value: s.voice,
            onChanged: (v) => n.set(s.copyWith(voice: v))),
        ListTile(
          title: const Text('English accent'),
          trailing: DropdownButton<String>(
            value: s.voiceLanguage,
            onChanged: (v) => n.set(s.copyWith(voiceLanguage: v)),
            items: const [
              DropdownMenuItem(value: 'en-IN', child: Text('South Asian')),
              DropdownMenuItem(value: 'en-GB', child: Text('British')),
              DropdownMenuItem(value: 'en-US', child: Text('American')),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OutlinedButton.icon(
              onPressed: () => ref
                  .read(feedbackProvider)
                  .announce(Beep.ok, 'Roll 12, Sita Sharma, 17 out of 20'),
              icon: const Icon(Icons.volume_up_outlined),
              label: const Text('Test beep and voice')),
        ),
        const Divider(height: 40),
        ListTile(
          title: const Text('When to ask for a check'),
          subtitle: Text('Readings below $percent% sure go to Review. '
              'Higher is safer but flags more sheets.'),
        ),
        Slider(
            value: s.minConfidence,
            min: 0.5,
            max: 0.99,
            label: '$percent%',
            divisions: 49,
            onChanged: (v) => n.set(s.copyWith(minConfidence: v))),
        const Divider(height: 40),
        ListTile(
          leading: const Icon(Icons.help_outline),
          title: const Text('How the app works'),
          onTap: () => context.push('/guide'),
        ),
        const ListTile(
          leading: Icon(Icons.lock_outline, color: Tone.ok),
          title: Text('Where the marks and photos go'),
          subtitle: Text('Marks go only to your school\'s server. To read a sheet, its photo is '
              'sent to the school\'s server, which has it read by an AI service (Google Gemini) '
              'and does not keep it. Without internet, the phone reads it alone.'),
        ),
      ]),
    );
  }
}

class _Account extends ConsumerWidget {
  const _Account();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Column(children: [
      ListTile(
        leading: const Icon(Icons.account_circle_outlined, size: 32),
        title: Text(session.name.isEmpty ? 'Logged in' : session.name),
        subtitle: Text('${session.email}\nSchool server: ${session.serverUrl}'),
        isThreeLine: true,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: OutlinedButton.icon(
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
          onPressed: () async {
            final pending = await ref.read(dbProvider).watchPending().first;
            if (!context.mounted) return;
            final ok = await confirm(context,
                title: 'Log out?',
                body: pending > 0
                    ? '$pending ${pending == 1 ? 'change has' : 'changes have'} not reached the school yet and '
                        'will be lost. Connect to the internet and wait for "Everything sent" first.'
                    : 'Your classes are removed from this phone. Log in again any time to get them back.',
                action: 'Log out');
            if (!ok) return;
            await ref.read(sessionProvider).api().logout().catchError((_) {});
            await ref.read(dbProvider).wipe();
            await ref.read(prefsProvider).remove('lastSynced');
            await session.loggedOut();
            ref.invalidate(syncProvider);
          },
        ),
      ),
    ]);
  }
}
