import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/session.dart';
import '../core/settings.dart';
import '../data/sync_store.dart';
import 'api.dart';
import 'cloud_reader.dart';

enum SyncPhase { idle, syncing, offline, failed }

class SyncState {
  const SyncState({this.phase = SyncPhase.idle, this.lastSynced, this.message, this.refused = const []});
  final SyncPhase phase;
  final DateTime? lastSynced;

  /// Why the last sync failed, fit to show.
  final String? message;

  /// Changes the server would not take, with the reason, from the last sync.
  final List<String> refused;
}

/// Keeps the phone and the school's server in step: sends what changed here,
/// takes in what changed there. Runs after login, a few seconds after any
/// change, every two minutes while the app is open, and on pull-to-refresh.
class SyncController extends Notifier<SyncState> {
  Timer? _timer, _soon;
  StreamSubscription<int>? _pending;
  Future<void>? _running;
  bool _again = false;

  @override
  SyncState build() {
    final prefs = ref.read(prefsProvider);
    final last = prefs.getInt('lastSynced');
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => sync());
    _pending = ref.read(dbProvider).watchPending().listen((n) {
      if (n == 0) return;
      _soon?.cancel();
      _soon = Timer(const Duration(seconds: 4), sync);
    });
    ref.onDispose(() {
      _timer?.cancel();
      _soon?.cancel();
      _pending?.cancel();
    });
    Future.microtask(sync);
    return SyncState(lastSynced: last == null ? null : DateTime.fromMillisecondsSinceEpoch(last));
  }

  /// Safe to call at any time; overlapping calls run one after the other.
  Future<void> sync() async {
    if (!ref.read(sessionProvider).loggedIn) return;
    if (_running != null) {
      _again = true;
      return _running;
    }
    state = SyncState(phase: SyncPhase.syncing, lastSynced: state.lastSynced, refused: state.refused);
    _running = _run();
    await _running;
    _running = null;
    if (_again) {
      _again = false;
      await sync();
    }
  }

  Future<void> _run() async {
    final session = ref.read(sessionProvider);
    final db = ref.read(dbProvider);
    final api = session.api();
    final refused = <String>[];
    try {
      for (final t in await db.dirtyTemplates()) {
        try {
          final r = await api.putTemplate(
              t.classId, t.reference, {'marksBox': t.marksBox, 'rollBox': t.rollBox, 'nameBox': t.nameBox});
          await db.templateUploaded(t, r.updatedAt, r.by);
        } on ApiException catch (e) {
          if (e.loggedOut) rethrow;
          refused.add('Answer sheet setup: ${e.message}');
        }
      }
      // Sheets scanned offline are read first, so their marks go up read.
      await ref.read(cloudReaderProvider).readWaiting();
      final sent = await db.pendingChanges();
      final snap = await api.sync(sent.body);
      final r = await db.applySnapshot(snap, sent);
      refused.addAll(r.refused);
      for (final classId in r.fetchTemplates) {
        final c = (snap['classes'] as List).cast<Map<String, dynamic>>().firstWhere((c) => c['id'] == classId);
        await db.storeServerTemplate(classId, await api.templatePhoto(classId), c['template'] as Map<String, dynamic>);
      }
      final now = DateTime.now();
      await ref.read(prefsProvider).setInt('lastSynced', now.millisecondsSinceEpoch);
      state = SyncState(lastSynced: now, refused: refused);
    } on OfflineException {
      state = SyncState(phase: SyncPhase.offline, lastSynced: state.lastSynced, refused: refused);
    } on ApiException catch (e) {
      if (e.loggedOut) await session.expired();
      state = SyncState(phase: SyncPhase.failed, lastSynced: state.lastSynced, message: e.message, refused: refused);
    } catch (e) {
      state = SyncState(
          phase: SyncPhase.failed, lastSynced: state.lastSynced, message: 'Could not sync: $e', refused: refused);
    }
  }
}

final syncProvider = NotifierProvider<SyncController, SyncState>(SyncController.new);

final pendingProvider = StreamProvider<int>((ref) => ref.watch(dbProvider).watchPending());
