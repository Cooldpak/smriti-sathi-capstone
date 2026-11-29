import 'dart:math';
import 'package:flutter/material.dart';
import 'data/patient_repository.dart';

void main() => runApp(const SmritiSathiApp());

class SmritiSathiApp extends StatelessWidget {
  const SmritiSathiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'Smriti Sathi', debugShowCheckedModeBanner: false, theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff176c51), brightness: Brightness.light), scaffoldBackgroundColor: const Color(0xfff4f7f3), useMaterial3: true, appBarTheme: const AppBarTheme(backgroundColor: Color(0xfff4f7f3), foregroundColor: Color(0xff173b32), centerTitle: false, elevation: 0), inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)))), textTheme: const TextTheme(bodyLarge: TextStyle(fontSize: 18), titleLarge: TextStyle(fontSize: 25, fontWeight: FontWeight.bold))), home: const AuthGate());
}

class Copy {
  const Copy(this.hi);
  final bool hi;
  String get title => hi ? '\u{938}\u{94d}\u{92e}\u{943}\u{924}\u{93f} \u{938}\u{93e}\u{925}\u{940}' : 'Smriti Sathi';
  String get greeting => hi ? '\u{928}\u{92e}\u{938}\u{94d}\u{924}\u{947}!' : 'Hello!';
  String get activities => hi ? '\u{92f}\u{93e}\u{926}\u{926}\u{93e}\u{936}\u{94d}\u{924} \u{915}\u{947} \u{916}\u{947}\u{932}' : 'Memory activities';
  String get reminders => hi ? '\u{92e}\u{947}\u{930}\u{947} \u{92f}\u{93e}\u{926}\u{926}\u{93e}\u{936}\u{94d}\u{924} \u{926}\u{93f}\u{928}' : 'My reminders';
  String get memory => hi ? '\u{91c}\u{94b}\u{921}\u{93c}\u{940} \u{92e}\u{93f}\u{932}\u{93e}\u{90f}\u{901}' : 'Match the pairs';
  String get routine => hi ? '\u{926}\u{93f}\u{928} \u{915}\u{93e} \u{915}\u{94d}\u{930}\u{92e}' : 'Daily routine';
  String get pattern => hi ? '\u{905}\u{917}\u{932}\u{93e} \u{92a}\u{948}\u{91f}\u{930}\u{94d}\u{928}' : 'What comes next?';
  String get prompt => hi ? '\u{906}\u{91c} \u{906}\u{92a} \u{915}\u{94d}\u{92f}\u{93e} \u{915}\u{930}\u{928}\u{93e} \u{91a}\u{93e}\u{939}\u{947}\u{902}\u{917}\u{947}?' : 'What would you like to do today?';
}

class AuthGate extends StatefulWidget { const AuthGate({super.key}); @override State<AuthGate> createState() => _AuthGateState(); }
class _AuthGateState extends State<AuthGate> {
  final repo = PatientRepository(); PatientProfile? patient; bool loading = true;
  @override void initState() { super.initState(); restore(); }
  Future<void> restore() async { try { await repo.restoreToken(); if (await repo.hasToken) patient = await repo.loadProfile(); } catch (_) { await repo.signOut(); } if (patient != null) repo.watchConnectivity(patientId: patient!.id); if (mounted) setState(() => loading = false); }
  void signedIn(PatientProfile p) { repo.watchConnectivity(patientId: p.id); setState(() => patient = p); }
  @override Widget build(BuildContext context) { if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator())); if (patient == null) return PatientLogin(repo: repo, onSignedIn: signedIn); return PatientHome(profile: patient!, repo: repo, onSignOut: () async { await repo.signOut(); setState(() => patient = null); }); }
}

class PatientLogin extends StatefulWidget {
  const PatientLogin({super.key, required this.repo, required this.onSignedIn}); final PatientRepository repo; final ValueChanged<PatientProfile> onSignedIn;
  @override State<PatientLogin> createState() => _PatientLoginState();
}
class _PatientLoginState extends State<PatientLogin> {
  final email = TextEditingController(), password = TextEditingController(), name = TextEditingController(), code = TextEditingController(); bool claim = false, busy = false; String? error;
  Future<void> submit() async { setState(() { busy = true; error = null; }); try { final p = claim ? await widget.repo.claimAccount(code: code.text.trim(), email: email.text.trim(), name: name.text.trim(), password: password.text) : await widget.repo.signIn(email.text.trim(), password.text); widget.onSignedIn(p); } catch (_) { setState(() => error = 'Sign-in failed. Check the details and your connection.'); } finally { if (mounted) setState(() => busy = false); } }
  @override void dispose() { email.dispose(); password.dispose(); name.dispose(); code.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Smriti Sathi')), body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const Icon(Icons.favorite_rounded, size: 58, color: Color(0xff176c51)), Text(claim ? 'Link patient account' : 'Patient sign in', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center), const SizedBox(height: 20), if (claim) ...[TextField(controller: name, decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder())), const SizedBox(height: 12), TextField(controller: code, decoration: const InputDecoration(labelText: 'One-time caregiver code', border: OutlineInputBorder())), const SizedBox(height: 12)], TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())), const SizedBox(height: 12), TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password (10 characters minimum)', border: OutlineInputBorder())), if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red))), const SizedBox(height: 18), SizedBox(height: 58, child: FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Please wait…' : claim ? 'Create account' : 'Sign in', style: const TextStyle(fontSize: 20)))), TextButton(onPressed: () => setState(() { claim = !claim; error = null; }), child: Text(claim ? 'Already linked? Sign in' : 'Have a caregiver code? Link account'))])))));
}

typedef SessionRecorder = Future<void> Function(String game, double accuracy, double responseTime, double errorRate);
class PatientHome extends StatefulWidget {
  const PatientHome({super.key, required this.profile, required this.repo, required this.onSignOut}); final PatientProfile profile; final PatientRepository repo; final VoidCallback onSignOut;
  @override State<PatientHome> createState() => _PatientHomeState();
}
class _PatientHomeState extends State<PatientHome> {
  late bool hi = widget.profile.language == 'hi';
  Future<void> save(String game, double accuracy, double responseTime, double errors) async { try { final level = await widget.repo.levelFor(widget.profile.id, game); await widget.repo.recordSession(patientId: widget.profile.id, game: game, accuracy: accuracy, responseTime: responseTime, errorRate: errors, level: level); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activity saved and queued to sync.'))); } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activity is saved on this device and will retry when connected.'))); } }
  @override Widget build(BuildContext context) {
    final c = Copy(hi);
    return Scaffold(
      appBar: AppBar(title: Text(c.title), actions: [
        TextButton(onPressed: widget.onSignOut, child: const Text('Sign out')),
        TextButton(onPressed: () => setState(() => hi = !hi), child: Text(hi ? 'English' : '\u{939}\u{93f}\u{928}\u{94d}\u{926}\u{940}')),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 28), children: [
        Card(clipBehavior: Clip.antiAlias, child: Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xff155d4a), Color(0xff2e8a67)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.spa_rounded, color: Colors.white, size: 34),
            const SizedBox(height: 14),
            Text('${c.greeting} ${widget.profile.name}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(c.prompt, style: const TextStyle(color: Color(0xffe4f4e9), fontSize: 16)),
          ]),
        )),
        const SizedBox(height: 14),
        HomeButton(icon: Icons.extension_rounded, label: c.activities, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ActivityMenu(copy: c, onSession: save, repo: widget.repo, patientId: widget.profile.id)))),
        const SizedBox(height: 10),
        HomeButton(icon: Icons.notifications_active_outlined, label: c.reminders, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReminderView(copy: c, profile: widget.profile, repo: widget.repo)))),
        const SizedBox(height: 18),
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.favorite_outline_rounded, color: Color(0xff176c51)), const SizedBox(width: 12), const Expanded(child: Text('Activities support engagement. They do not diagnose or replace medical care.', style: TextStyle(fontSize: 15)))]))),
      ]),
    );
  }
}

class HomeButton extends StatelessWidget { const HomeButton({super.key, required this.icon, required this.label, required this.onPressed}); final IconData icon; final String label; final VoidCallback onPressed; @override Widget build(BuildContext context) => SizedBox(height: 74, child: FilledButton.icon(onPressed: onPressed, icon: Icon(icon, size: 27), label: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), style: FilledButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))))); }

class ActivityMenu extends StatelessWidget {
  const ActivityMenu({super.key, required this.copy, required this.onSession, required this.repo, required this.patientId});
  final Copy copy; final SessionRecorder onSession; final PatientRepository repo; final int patientId;
  static const items = <(String, String, IconData)>[
    ('memory-match', 'Picture pairs', Icons.grid_view_rounded),
    ('routine-sequence', 'Daily routine', Icons.wb_sunny_outlined),
    ('pattern-recognition', 'What comes next?', Icons.palette_outlined),
    ('number-recall', 'Number echo', Icons.pin_outlined),
    ('location-recall', 'Location memory', Icons.my_location_rounded),
    ('change-detect', 'Find what changed', Icons.find_replace_rounded),
    ('name-pairs', 'Name and picture pairs', Icons.people_alt_outlined),
    ('routine-order', 'Put the day in order', Icons.event_note_rounded),
    ('color-pattern', 'Color pattern', Icons.color_lens_outlined),
    ('object-recall', 'Remember the objects', Icons.category_outlined),
  ];
  Future<void> open(BuildContext context, String game) async {
    final level = await repo.levelFor(patientId, game);
    if (!context.mounted) return;
    final Widget page = game == 'memory-match'
      ? MemoryGame(copy: copy, onSession: onSession, level: level)
      : game == 'routine-sequence'
        ? RoutineGame(copy: copy, onSession: onSession, level: level)
        : game == 'pattern-recognition'
          ? PatternGame(copy: copy, onSession: onSession, level: level)
          : QuickRecallGame(copy: copy, onSession: onSession, level: level, game: game, title: items.firstWhere((item) => item.$1 == game).$2);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(copy.activities)),
    body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
      Text('Choose an activity', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 5), const Text('Play at your own pace. Take a break whenever you like.'),
      const SizedBox(height: 18),
      GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: .92),
        itemBuilder: (context, i) { final item = items[i]; return Card(child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => open(context, item.$1), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 48, height: 48, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(15)), child: Icon(item.$3, color: Theme.of(context).colorScheme.primary)), const Spacer(), Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)), const SizedBox(height: 8), Text('Level up as you play', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)), const SizedBox(height: 5), const Row(children: [Text('Play'), SizedBox(width: 5), Icon(Icons.arrow_forward_rounded, size: 16)])])))); }),
    ]),
  );
}

class ReminderView extends StatefulWidget { const ReminderView({super.key, required this.copy, required this.profile, required this.repo}); final Copy copy; final PatientProfile profile; final PatientRepository repo; @override State<ReminderView> createState() => _ReminderViewState(); }
class _ReminderViewState extends State<ReminderView> {
  late Future<List<Map<String, dynamic>>> rows = widget.repo.reminders(widget.profile.id);
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.copy.reminders)), body: FutureBuilder<List<Map<String, dynamic>>>(future: rows, builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator()); if (snapshot.hasError) return Center(child: TextButton(onPressed: () => setState(() => rows = widget.repo.reminders(widget.profile.id)), child: const Text('Could not load reminders. Tap to retry.'))); final list = snapshot.data ?? []; if (list.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(28), child: Text('No reminders are scheduled right now.', style: TextStyle(fontSize: 22)))); return ListView(padding: const EdgeInsets.all(16), children: list.map((r) => Card(child: ListTile(leading: const Icon(Icons.notifications_outlined), title: Text(r['title'] as String, style: const TextStyle(fontSize: 20)), subtitle: Text('${r['kind']} · ${DateTime.parse(r['due_at'] as String).toLocal()}'), trailing: r['status'] == 'pending' ? IconButton(tooltip: 'Mark complete', icon: const Icon(Icons.check_circle_outline), onPressed: () async { await widget.repo.completeReminder(r['id'] as int); setState(() => rows = widget.repo.reminders(widget.profile.id)); }) : const Icon(Icons.check_circle, color: Colors.green)))).toList()); }));
}

abstract class GameState<T extends StatefulWidget> extends State<T> {
  Copy get copy;
  SessionRecorder get onSession;
  int get level;
  final watch = Stopwatch();
  double get timeScore => min(1, watch.elapsedMilliseconds / 120000).toDouble();
  void finish(String game, double accuracy, double errors) { final a = accuracy.clamp(0, 1).toDouble(), e = errors.clamp(0, 1).toDouble(); onSession(game, a, timeScore, e); final score = (0.5 * a + 0.3 * (1 - timeScore) + 0.2 * (1 - e)) * 100; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Activity score: ${score.round()}%  |  Level $level complete'))); }
}

class QuickRecallGame extends StatefulWidget {
  const QuickRecallGame({super.key, required this.copy, required this.onSession, required this.level, required this.game, required this.title});
  final Copy copy; final SessionRecorder onSession; final int level; final String game, title;
  @override State<QuickRecallGame> createState() => _QuickRecallGameState();
}
class _QuickRecallGameState extends GameState<QuickRecallGame> {
  @override Copy get copy => widget.copy;
  @override SessionRecorder get onSession => widget.onSession;
  @override int get level => widget.level;
  final random = Random();
  bool showing = true, done = false;
  int round = 0, errors = 0, attempts = 0, correctActions = 0, position = 0, targetIndex = 0;
  String prompt = '', answer = '';
  List<String> options = [], sequence = [], displayItems = [];
  List<String> allNames = const ['Asha', 'Ravi', 'Meera', 'Arun', 'Leela', 'Kiran', 'Nila', 'Dev'];
  List<String> get allObjects => [for (final cp in [0x1F34E, 0x1F511, 0x2615, 0x1F4D6, 0x1F337, 0x1F388, 0x1F319, 0x1F34B, 0x1F9F8, 0x2B50, 0x1F9E2, 0x1F944]) String.fromCharCode(cp)];
  List<String> routine = const ['Wake up', 'Wash and dress', 'Have breakfast', 'Take a walk', 'Have lunch', 'Rest', 'Have dinner', 'Get ready for bed'];
  int get rounds => widget.game == 'routine-order' ? min(8, 2 + (level + 1) ~/ 2).toInt() : min(8, 2 + level).toInt();
  @override void initState() { super.initState(); watch.start(); WidgetsBinding.instance.addPostFrameCallback((_) => nextRound()); }
  void nextRound() {
    if (!mounted || done) return;
    if (round >= rounds) { complete(); return; }
    setState(() { showing = true; position = 0; options = []; displayItems = []; prompt = ''; });
    final delay = Duration(milliseconds: max(850, 2800 - (level - 1) * 150));
    if (widget.game == 'number-recall') {
      final digits = List.generate(10, (i) => '$i'); sequence = List.generate(min(10, level + 2).toInt(), (_) => digits[random.nextInt(digits.length)]); displayItems = [...sequence]; prompt = 'Remember these digits';
      Future<void>.delayed(delay, () { if (!mounted || done) return; setState(() { showing = false; displayItems = []; options = digits; prompt = 'Repeat the digits in order'; }); });
    } else if (widget.game == 'location-recall') {
      final side = min(6, 2 + (level - 1) ~/ 2).toInt(); targetIndex = random.nextInt(side * side); displayItems = List.generate(side * side, (i) => i == targetIndex ? String.fromCharCode(0x25CF) : ''); prompt = 'Remember the highlighted place';
      Future<void>.delayed(delay, () { if (!mounted || done) return; setState(() { showing = false; displayItems = List.generate(side * side, (i) => '$i'); prompt = 'Tap the place that was highlighted'; }); });
    } else if (widget.game == 'change-detect') {
      final count = min(10, 4 + level).toInt(); displayItems = (List<String>.from(allObjects)..shuffle(random)).take(count).toList(); final changed = random.nextInt(count); final after = [...displayItems]; final alternatives = allObjects.where((e) => !displayItems.contains(e)).toList(); after[changed] = alternatives[random.nextInt(alternatives.length)]; targetIndex = changed; prompt = 'Remember the pictures';
      Future<void>.delayed(delay, () { if (!mounted || done) return; setState(() { showing = false; displayItems = after; prompt = 'Which picture changed position?'; }); });
    } else if (widget.game == 'object-recall') {
      final count = min(8, 3 + (level + 1) ~/ 2).toInt(); final seen = (List<String>.from(allObjects)..shuffle(random)).take(count).toList(); answer = seen.first; final distractors = allObjects.where((e) => !seen.contains(e)).toList()..shuffle(random); options = [answer, ...distractors.take(3)]..shuffle(random); displayItems = seen; prompt = 'Remember these objects';
      Future<void>.delayed(delay, () { if (!mounted || done) return; setState(() { showing = false; displayItems = []; prompt = 'Which object did you see?'; }); });
    } else if (widget.game == 'name-pairs') {
      final count = min(allNames.length, 2 + level).toInt(); final names = allNames.take(count).toList()..shuffle(random); final pairs = List.generate(count, (i) => '${allObjects[i]} ${names[i]}'); displayItems = pairs; final itemIndex = round % count; final parts = pairs[itemIndex].split(' '); answer = parts.last; prompt = 'Remember each picture with its name';
      Future<void>.delayed(delay, () { if (!mounted || done) return; final distractors = names.where((n) => n != answer).toList()..shuffle(random); setState(() { showing = false; displayItems = [parts.first]; options = [answer, ...distractors.take(3)]..shuffle(random); prompt = 'Which name belongs with this picture?'; }); });
    } else if (widget.game == 'routine-order') {
      final steps = routine.take(min(routine.length, 2 + (level + 1) ~/ 2).toInt()).toList(); position = min(round, steps.length - 1).toInt(); answer = steps[position]; options = steps.skip(position).toList()..shuffle(random); prompt = 'Choose daily activity ${position + 1} in order'; showing = false;
    } else {
      final colors = [for (final cp in [0x1F534, 0x1F535, 0x1F7E2, 0x1F7E1]) String.fromCharCode(cp)]; final cycleLength = min(4, 2 + (level - 1) ~/ 3).toInt(); final cycle = colors.take(cycleLength).toList(); final count = min(10, level + 3).toInt(); displayItems = List.generate(count, (i) => cycle[i % cycleLength]); answer = cycle[count % cycleLength]; options = [...colors]..shuffle(random); prompt = 'What color comes next?'; showing = false;
    }
    if (mounted) setState(() {});
  }
  void choose(String value) {
    if (done || showing) return;
    attempts++;
    if (widget.game == 'number-recall') {
      if (value == sequence[position]) { correctActions++; position++; if (position == sequence.length) correctRound(); else setState(() => prompt = 'Good. ${position} of ${sequence.length}'); }
      else { errors++; position = 0; setState(() => prompt = 'Try the sequence again from the beginning.'); }
      return;
    }
    final correct = widget.game == 'location-recall' || widget.game == 'change-detect' ? int.tryParse(value) == targetIndex : value == answer;
    if (correct) { correctActions++; correctRound(); } else { errors++; setState(() => prompt = 'Try again. Take your time.'); }
  }
  void correctRound() { round++; if (round >= rounds) { complete(); } else { setState(() => prompt = 'Nice work. Next one coming up.'); Future<void>.delayed(const Duration(milliseconds: 450), nextRound); } }
  void complete() { if (done) return; done = true; final accuracy = attempts == 0 ? 0.0 : (correctActions / attempts).clamp(0.0, 1.0); final errorRate = attempts == 0 ? 0.0 : (errors / attempts).clamp(0.0, 1.0); finish(widget.game, accuracy, errorRate); final score = (0.5 * accuracy + 0.3 * (1 - timeScore) + 0.2 * (1 - errorRate)) * 100; showDialog<void>(context: context, builder: (_) => AlertDialog(title: const Text('Well done!'), content: Text('Score: ${score.round()}%  |  Level ${level} complete. Next time: level ${min(10, level + 1)}.'), actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('Done'))])); }
  @override Widget build(BuildContext context) {
    final grid = widget.game == 'location-recall' || widget.game == 'change-detect';
    final choices = widget.game == 'object-recall' || widget.game == 'name-pairs' || widget.game == 'routine-order' || widget.game == 'color-pattern';
    return Scaffold(appBar: AppBar(title: Text(widget.title), actions: [Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18), child: Text('Level $level / 10', style: const TextStyle(fontWeight: FontWeight.bold)))]), body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [Text(prompt, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center), const SizedBox(height: 22), if (grid) GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: displayItems.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: widget.game == 'location-recall' ? min(6, 2 + (level - 1) ~/ 2).toInt() : 4, crossAxisSpacing: 10, mainAxisSpacing: 10), itemBuilder: (_, i) => showing ? Card(color: widget.game == 'location-recall' && i == targetIndex ? Colors.amber.shade300 : Colors.white, child: Center(child: Text(displayItems[i], style: const TextStyle(fontSize: 26)))) : FilledButton(onPressed: () => choose('$i'), child: Text(widget.game == 'location-recall' ? ' ' : displayItems[i], style: const TextStyle(fontSize: 25)))), if (!grid && displayItems.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(18), child: Center(child: Text(displayItems.join('    '), style: const TextStyle(fontSize: 25), textAlign: TextAlign.center)))), if (choices && !showing) Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: options.map((option) => FilledButton(onPressed: () => choose(option), child: Text(option, style: const TextStyle(fontSize: 19)))).toList()), if (widget.game == 'number-recall' && !showing) Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: options.map((digit) => FilledButton(onPressed: () => choose(digit), child: Text(digit, style: const TextStyle(fontSize: 19)))).toList()), if (!showing && prompt.startsWith('Good.')) const SizedBox(height: 12), const SizedBox(height: 18), Text('A small step is still progress.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xff698077)))])));
  }
}

class MemoryGame extends StatefulWidget { const MemoryGame({super.key, required this.copy, required this.onSession, required this.level}); final Copy copy; final SessionRecorder onSession; final int level; @override State<MemoryGame> createState() => _MemoryGameState(); }
class _MemoryGameState extends GameState<MemoryGame> {
  @override Copy get copy => widget.copy;
  @override SessionRecorder get onSession => widget.onSession;
  @override int get level => widget.level;
  final faces = const ['🌼', '🪁', '☀️', '🍎', '🪷', '🦋', '🥭', '🎈']; late List<String> cards; final open = <int>{}, matched = <int>{}; int moves = 0; int get pairs => min(faces.length, 2 + level).toInt();
  void newRound() { final deck = [...faces.take(pairs), ...faces.take(pairs)]; deck.shuffle(Random()); cards = deck; }
  @override void initState() { super.initState(); newRound(); watch.start(); }
  void tap(int i) { if (open.contains(i) || matched.contains(i) || open.length == 2) return; setState(() => open.add(i)); if (open.length == 2) { moves++; final pair = open.toList(); Future<void>.delayed(const Duration(milliseconds: 650), () { if (!mounted) return; setState(() { if (cards[pair[0]] == cards[pair[1]]) matched.addAll(pair); open.clear(); }); if (matched.length == cards.length) { finish('memory-match', pairs / moves, (moves - pairs) / moves); _result(); } }); } }
  void _result() => showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(copy.hi ? 'बहुत अच्छा!' : 'Well done!'), content: Text('${copy.hi ? 'प्रयास' : 'Moves'}: $moves'), actions: [TextButton(onPressed: () { Navigator.pop(context); setState(() { newRound(); matched.clear(); open.clear(); moves = 0; watch..reset()..start(); }); }, child: Text(copy.hi ? 'फिर से खेलें' : 'Play again'))]));
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(copy.memory), actions: [Padding(padding: const EdgeInsets.all(18), child: Text('Level $level / 10', style: const TextStyle(fontWeight: FontWeight.bold)))]), body: Column(children: [Padding(padding: const EdgeInsets.all(16), child: Text(copy.hi ? 'दो समान चित्र खोजें' : 'Find the matching pictures', style: const TextStyle(fontSize: 21))), Expanded(child: GridView.builder(padding: const EdgeInsets.all(16), itemCount: cards.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14), itemBuilder: (_, i) { final shown = open.contains(i) || matched.contains(i); return Semantics(button: true, label: shown ? cards[i] : 'Card', child: FilledButton(onPressed: () => tap(i), child: Text(shown ? cards[i] : '●', style: const TextStyle(fontSize: 42)))); })), Padding(padding: const EdgeInsets.all(16), child: Text('${copy.hi ? 'प्रयास' : 'Moves'}: $moves', style: const TextStyle(fontSize: 19)))]));
}

class RoutineGame extends StatefulWidget { const RoutineGame({super.key, required this.copy, required this.onSession, required this.level}); final Copy copy; final SessionRecorder onSession; final int level; @override State<RoutineGame> createState() => _RoutineGameState(); }
class _RoutineGameState extends GameState<RoutineGame> {
  @override Copy get copy => widget.copy;
  @override SessionRecorder get onSession => widget.onSession;
  @override int get level => widget.level;
  late final steps = (copy.hi ? ['🌅  उठना', '🪥  दाँत साफ़ करना', '🍽️  नाश्ता करना', '🚶  टहलना', '📖  अख़बार पढ़ना'] : ['🌅  Wake up', '🪥  Brush teeth', '🍽️  Have breakfast', '🚶  Take a walk', '📖  Read the newspaper']).take(min(5, 2 + level ~/ 2).toInt()).toList(); int step = 0, tries = 0; bool completed = false;
  @override void initState() { super.initState(); watch.start(); }
  void choose(String value) { if (completed) return; tries++; final correct = value == steps[step]; setState(() { if (correct) step++; if (step == steps.length) completed = true; }); if (completed) { finish('routine-sequence', steps.length / tries, (tries - steps.length) / tries); showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(copy.hi ? 'बहुत अच्छा!' : 'Well done!'), content: Text(copy.hi ? 'आपने क्रम पूरा कर लिया।' : 'You completed the sequence.'))); } }
  @override Widget build(BuildContext context) { final options = [...steps]..shuffle(Random(step + 1)); return Scaffold(appBar: AppBar(title: Text(copy.routine), actions: [Padding(padding: const EdgeInsets.all(18), child: Text('Level $level / 10', style: const TextStyle(fontWeight: FontWeight.bold)))]), body: ListView(padding: const EdgeInsets.all(20), children: [Text(copy.hi ? 'सुबह का सही क्रम चुनें' : 'Choose each step in the morning routine', style: const TextStyle(fontSize: 21)), const SizedBox(height: 12), Text('${copy.hi ? 'अगला कदम' : 'Next step'}: ${step + 1} / ${steps.length}'), const SizedBox(height: 16), ...options.map((s) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: SizedBox(height: 64, child: OutlinedButton(onPressed: () => choose(s), child: Text(s, style: const TextStyle(fontSize: 20))))))])); }
}

class PatternGame extends StatefulWidget { const PatternGame({super.key, required this.copy, required this.onSession, required this.level}); final Copy copy; final SessionRecorder onSession; final int level; @override State<PatternGame> createState() => _PatternGameState(); }
class _PatternGameState extends GameState<PatternGame> {
  @override Copy get copy => widget.copy;
  @override SessionRecorder get onSession => widget.onSession;
  @override int get level => widget.level;
  int tries = 0, rounds = 0; bool completed = false; String? message; int get targetRounds => min(5, 1 + level ~/ 2).toInt();
  @override void initState() { super.initState(); watch.start(); }
  void answer(String choice) { if (completed) return; tries++; if (choice == '🔴') { rounds++; completed = rounds >= targetRounds; message = completed ? (copy.hi ? 'बहुत अच्छा!' : 'Well done!') : (copy.hi ? 'सही! अगला पैटर्न।' : 'Correct! Next pattern.'); if (completed) finish('pattern-recognition', rounds / tries, (tries - rounds) / tries); } else { message = copy.hi ? 'फिर कोशिश करें।' : 'Try again.'; } setState(() {}); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(copy.pattern), actions: [Padding(padding: const EdgeInsets.all(18), child: Text('Level $level / 10', style: const TextStyle(fontWeight: FontWeight.bold)))]), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(copy.hi ? 'पैटर्न आगे बढ़ाएँ' : 'Continue the pattern', style: const TextStyle(fontSize: 23)), const SizedBox(height: 22), const Text('🔴  🔵  🔴  🔵  ?', style: TextStyle(fontSize: 34)), const SizedBox(height: 22), Wrap(spacing: 12, children: ['🔴', '🔵', '🟢'].map((choice) => FilledButton(onPressed: () => answer(choice), child: Text(choice, style: const TextStyle(fontSize: 28)))).toList()), if (message != null) Padding(padding: const EdgeInsets.all(18), child: Text(message!, style: const TextStyle(fontSize: 20)))]))));
}
