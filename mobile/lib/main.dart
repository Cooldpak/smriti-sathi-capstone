import 'dart:math';
import 'package:flutter/material.dart';
import 'data/patient_repository.dart';

void main() => runApp(const SmritiSathiApp());

class SmritiSathiApp extends StatelessWidget {
  const SmritiSathiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'Smriti Sathi', debugShowCheckedModeBanner: false, theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff176c51)), scaffoldBackgroundColor: const Color(0xfff3f7f3), useMaterial3: true, textTheme: const TextTheme(bodyLarge: TextStyle(fontSize: 20), titleLarge: TextStyle(fontSize: 25, fontWeight: FontWeight.bold))), home: const AuthGate());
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
  @override Widget build(BuildContext context) { final c = Copy(hi); return Scaffold(appBar: AppBar(title: Text(c.title), actions: [TextButton(onPressed: widget.onSignOut, child: const Text('Sign out')), TextButton(onPressed: () => setState(() => hi = !hi), child: Text(hi ? 'English' : '\u{939}\u{93f}\u{928}\u{94d}\u{926}\u{940}'))]), body: ListView(padding: const EdgeInsets.all(20), children: [Text('${c.greeting} ${widget.profile.name}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text(c.prompt), const SizedBox(height: 24), HomeButton(icon: Icons.extension_rounded, label: c.activities, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ActivityMenu(copy: c, onSession: save, repo: widget.repo, patientId: widget.profile.id)))), const SizedBox(height: 14), HomeButton(icon: Icons.notifications_active_outlined, label: c.reminders, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReminderView(copy: c, profile: widget.profile, repo: widget.repo)))), const SizedBox(height: 28), const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Activities support engagement. They do not diagnose or replace medical care.', style: TextStyle(fontSize: 16))))])); }
}

class HomeButton extends StatelessWidget { const HomeButton({super.key, required this.icon, required this.label, required this.onPressed}); final IconData icon; final String label; final VoidCallback onPressed; @override Widget build(BuildContext context) => SizedBox(height: 82, child: FilledButton.icon(onPressed: onPressed, icon: Icon(icon, size: 30), label: Text(label, style: const TextStyle(fontSize: 21)), style: FilledButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 22)))); }

class ActivityMenu extends StatelessWidget {
  const ActivityMenu({super.key, required this.copy, required this.onSession, required this.repo, required this.patientId}); final Copy copy; final SessionRecorder onSession; final PatientRepository repo; final int patientId;
  Future<void> open(BuildContext context, String game) async { final level = await repo.levelFor(patientId, game); if (!context.mounted) return; final Widget page = game == 'memory-match' ? MemoryGame(copy: copy, onSession: onSession, level: level) : game == 'routine-sequence' ? RoutineGame(copy: copy, onSession: onSession, level: level) : PatternGame(copy: copy, onSession: onSession, level: level); Navigator.push(context, MaterialPageRoute(builder: (_) => page)); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(copy.activities)), body: ListView(padding: const EdgeInsets.all(20), children: [HomeButton(icon: Icons.grid_view_rounded, label: copy.memory, onPressed: () => open(context, 'memory-match')), const SizedBox(height: 14), HomeButton(icon: Icons.wb_sunny_outlined, label: copy.routine, onPressed: () => open(context, 'routine-sequence')), const SizedBox(height: 14), HomeButton(icon: Icons.palette_outlined, label: copy.pattern, onPressed: () => open(context, 'pattern-recognition'))]));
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
  void finish(String game, double accuracy, double errors) { onSession(game, accuracy.clamp(0, 1).toDouble(), timeScore, errors.clamp(0, 1).toDouble()); }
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
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(copy.memory)), body: Column(children: [Padding(padding: const EdgeInsets.all(16), child: Text(copy.hi ? 'दो समान चित्र खोजें' : 'Find the matching pictures', style: const TextStyle(fontSize: 21))), Expanded(child: GridView.builder(padding: const EdgeInsets.all(16), itemCount: cards.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14), itemBuilder: (_, i) { final shown = open.contains(i) || matched.contains(i); return Semantics(button: true, label: shown ? cards[i] : 'Card', child: FilledButton(onPressed: () => tap(i), child: Text(shown ? cards[i] : '●', style: const TextStyle(fontSize: 42)))); })), Padding(padding: const EdgeInsets.all(16), child: Text('${copy.hi ? 'प्रयास' : 'Moves'}: $moves', style: const TextStyle(fontSize: 19)))]));
}

class RoutineGame extends StatefulWidget { const RoutineGame({super.key, required this.copy, required this.onSession, required this.level}); final Copy copy; final SessionRecorder onSession; final int level; @override State<RoutineGame> createState() => _RoutineGameState(); }
class _RoutineGameState extends GameState<RoutineGame> {
  @override Copy get copy => widget.copy;
  @override SessionRecorder get onSession => widget.onSession;
  @override int get level => widget.level;
  late final steps = (copy.hi ? ['🌅  उठना', '🪥  दाँत साफ़ करना', '🍽️  नाश्ता करना', '🚶  टहलना', '📖  अख़बार पढ़ना'] : ['🌅  Wake up', '🪥  Brush teeth', '🍽️  Have breakfast', '🚶  Take a walk', '📖  Read the newspaper']).take(min(5, 2 + level ~/ 2).toInt()).toList(); int step = 0, tries = 0; bool completed = false;
  @override void initState() { super.initState(); watch.start(); }
  void choose(String value) { if (completed) return; tries++; final correct = value == steps[step]; setState(() { if (correct) step++; if (step == steps.length) completed = true; }); if (completed) { finish('routine-sequence', steps.length / tries, (tries - steps.length) / tries); showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(copy.hi ? 'बहुत अच्छा!' : 'Well done!'), content: Text(copy.hi ? 'आपने क्रम पूरा कर लिया।' : 'You completed the sequence.'))); } }
  @override Widget build(BuildContext context) { final options = [...steps]..shuffle(Random(step + 1)); return Scaffold(appBar: AppBar(title: Text(copy.routine)), body: ListView(padding: const EdgeInsets.all(20), children: [Text(copy.hi ? 'सुबह का सही क्रम चुनें' : 'Choose each step in the morning routine', style: const TextStyle(fontSize: 21)), const SizedBox(height: 12), Text('${copy.hi ? 'अगला कदम' : 'Next step'}: ${step + 1} / ${steps.length}'), const SizedBox(height: 16), ...options.map((s) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: SizedBox(height: 64, child: OutlinedButton(onPressed: () => choose(s), child: Text(s, style: const TextStyle(fontSize: 20))))))])); }
}

class PatternGame extends StatefulWidget { const PatternGame({super.key, required this.copy, required this.onSession, required this.level}); final Copy copy; final SessionRecorder onSession; final int level; @override State<PatternGame> createState() => _PatternGameState(); }
class _PatternGameState extends GameState<PatternGame> {
  @override Copy get copy => widget.copy;
  @override SessionRecorder get onSession => widget.onSession;
  @override int get level => widget.level;
  int tries = 0, rounds = 0; bool completed = false; String? message; int get targetRounds => min(5, 1 + level ~/ 2).toInt();
  @override void initState() { super.initState(); watch.start(); }
  void answer(String choice) { if (completed) return; tries++; if (choice == '🔴') { rounds++; completed = rounds >= targetRounds; message = completed ? (copy.hi ? 'बहुत अच्छा!' : 'Well done!') : (copy.hi ? 'सही! अगला पैटर्न।' : 'Correct! Next pattern.'); if (completed) finish('pattern-recognition', rounds / tries, (tries - rounds) / tries); } else { message = copy.hi ? 'फिर कोशिश करें।' : 'Try again.'; } setState(() {}); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(copy.pattern)), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(copy.hi ? 'पैटर्न आगे बढ़ाएँ' : 'Continue the pattern', style: const TextStyle(fontSize: 23)), const SizedBox(height: 22), const Text('🔴  🔵  🔴  🔵  ?', style: TextStyle(fontSize: 34)), const SizedBox(height: 22), Wrap(spacing: 12, children: ['🔴', '🔵', '🟢'].map((choice) => FilledButton(onPressed: () => answer(choice), child: Text(choice, style: const TextStyle(fontSize: 28)))).toList()), if (message != null) Padding(padding: const EdgeInsets.all(18), child: Text(message!, style: const TextStyle(fontSize: 20)))]))));
}
