import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../services/timer_notification_service.dart';
import '../theme/app_palette.dart';

/// Halaman keempat: memilih resep/durasi, menjalankan timer, dan menerima
/// pengingat saat hitung mundur berakhir.
class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key, required this.recipes, this.now});

  final List<Recipe> recipes;
  final DateTime Function()? now;

  @override
  State<TimerScreen> createState() => TimerScreenState();
}

class TimerScreenState extends State<TimerScreen> with WidgetsBindingObserver {
  static const List<int> _presets = [1, 5, 10, 15, 30];

  Timer? _ticker;
  DateTime? _deadline;
  String? _selectedRecipeId;
  int _selectedMinutes = 5;
  Duration _remaining = const Duration(minutes: 5);
  bool _running = false;
  bool _paused = false;
  bool _finished = false;

  Recipe? get _selectedRecipe {
    for (final recipe in widget.recipes) {
      if (recipe.id == _selectedRecipeId) return recipe;
    }
    return null;
  }

  String get _timerLabel => _selectedRecipe?.title ?? 'Timer memasak';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    // Alarm Android sengaja tidak dibatalkan supaya tetap muncul ketika
    // aplikasi ditutup setelah timer dimulai.
    super.dispose();
  }

  bool get hasSession => _running || _paused;

  void startRecipe(Recipe recipe) {
    _reset();
    _chooseRecipe(recipe.id);
    _start();
  }

  void stopSession() => _reset();

  void _chooseMinutes(int minutes) {
    if (_running) return;
    _ticker?.cancel();
    setState(() {
      _selectedMinutes = minutes;
      _remaining = Duration(minutes: minutes);
      _deadline = null;
      _paused = false;
      _finished = false;
    });
  }

  void _chooseRecipe(String? id) {
    if (_running) return;
    Recipe? recipe;
    for (final item in widget.recipes) {
      if (item.id == id) {
        recipe = item;
        break;
      }
    }
    setState(() => _selectedRecipeId = id);
    _chooseMinutes(recipe?.durationMinutes.clamp(1, 120).toInt() ?? 5);
  }

  void _start() {
    if (_running || _remaining == Duration.zero) return;
    final deadline = (widget.now?.call() ?? DateTime.now()).add(_remaining);
    setState(() {
      _running = true;
      _paused = false;
      _finished = false;
      _deadline = deadline;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    unawaited(_scheduleNotification(deadline));
  }

  Future<void> _scheduleNotification(DateTime deadline) async {
    final granted = await TimerNotificationService.schedule(
      deadline: deadline,
      recipeName: _timerLabel,
    );
    if (!granted && mounted && _running && _deadline == deadline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notifikasi sistem belum diizinkan atau tidak tersedia. Timer tetap berjalan di aplikasi.'),
        ),
      );
    }
  }

  void _tick() {
    if (!_running || _deadline == null || !mounted) return;
    final remaining = _deadline!.difference((widget.now?.call() ?? DateTime.now()));
    if (remaining <= Duration.zero) {
      _ticker?.cancel();
      setState(() {
        _remaining = Duration.zero;
        _deadline = null;
        _running = false;
        _paused = false;
        _finished = true;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('⏰ Waktu habis! Periksa kematangan $_timerLabel.'),
          duration: const Duration(seconds: 5),
        ));
    } else {
      // Gunakan waktu akhir nyata agar tidak meleset ketika aplikasi di-background.
      setState(() => _remaining = Duration(seconds: (remaining.inMilliseconds / 1000).ceil()));
    }
  }

  void _pause() {
    if (!_running || _deadline == null) return;
    final remaining = _deadline!.difference((widget.now?.call() ?? DateTime.now()));
    _ticker?.cancel();
    unawaited(TimerNotificationService.cancel());
    setState(() {
      _remaining = remaining > Duration.zero ? remaining : Duration.zero;
      _deadline = null;
      _running = false;
      _paused = _remaining > Duration.zero;
      _finished = _remaining == Duration.zero;
    });
  }

  void _reset() {
    _ticker?.cancel();
    unawaited(TimerNotificationService.cancel());
    setState(() {
      _remaining = Duration(minutes: _selectedMinutes);
      _deadline = null;
      _running = false;
      _paused = false;
      _finished = false;
    });
  }

  String _format(Duration value) {
    final seconds = value.inSeconds;
    final minutes = (seconds ~/ 60) % 60;
    final hours = seconds ~/ 3600;
    final secs = seconds % 60;
    String pad(int n) => n.toString().padLeft(2, '0');
    return hours > 0 ? '${pad(hours)}:${pad(minutes)}:${pad(secs)}' : '${pad(seconds ~/ 60)}:${pad(secs)}';
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedRecipe;
    final progress = (1 - _remaining.inMilliseconds / (_selectedMinutes * 60000)).clamp(0.0, 1.0);
    final status = _finished
        ? 'Selesai!'
        : _running
            ? 'Sedang memasak…'
            : _paused
                ? 'Timer dijeda'
                : 'Siap memulai';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    _TimerIcon(),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Timer Memasak',
                              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: AppPalette.ink)),
                          SizedBox(height: 4),
                          Text('Pengingat waktu agar masakan tidak terlewat',
                              style: TextStyle(fontSize: 12, color: AppPalette.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: AppPalette.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pilih resep (opsional)',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: ValueKey(_selectedRecipeId),
                        value: _selectedRecipeId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppPalette.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(color: AppPalette.line),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        ),
                        hint: const Text('Timer bebas (tanpa resep)'),
                        items: [
                          const DropdownMenuItem<String>(value: '', child: Text('Timer bebas')),
                          ...widget.recipes.map(
                            (recipe) => DropdownMenuItem<String>(
                              value: recipe.id,
                              child: Text(recipe.title, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: _running ? null : (value) => _chooseRecipe(value == '' ? null : value),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        selected == null
                            ? 'Pilih durasi sendiri, atau pilih resep untuk memakai estimasi waktunya.'
                            : 'Estimasi memasak ${selected.title}: ${selected.durationMinutes} menit untuk ${selected.servings} porsi.',
                        style: const TextStyle(fontSize: 12, color: AppPalette.muted, height: 1.5),
                      ),
                      const SizedBox(height: 22),
                      const Text('Durasi timer', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final minutes in _presets)
                            ChoiceChip(
                              label: Text('$minutes menit'),
                              selected: _selectedMinutes == minutes,
                              onSelected: _running ? null : (_) => _chooseMinutes(minutes),
                              selectedColor: AppPalette.peach,
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _selectedMinutes == minutes ? AppPalette.primaryDark : AppPalette.ink,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Atur manual', style: TextStyle(fontSize: 12, color: AppPalette.muted)),
                          Text('$_selectedMinutes menit',
                              style: const TextStyle(fontWeight: FontWeight.w800, color: AppPalette.primary)),
                        ],
                      ),
                      Slider(
                        value: _selectedMinutes.toDouble(),
                        min: 1,
                        max: 120,
                        divisions: 119,
                        label: '$_selectedMinutes menit',
                        activeColor: AppPalette.primary,
                        onChanged: _running ? null : (value) => _chooseMinutes(value.round()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 27, 20, 23),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppPalette.line),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 11,
                                backgroundColor: AppPalette.peach,
                                valueColor: const AlwaysStoppedAnimation<Color>(AppPalette.primary),
                                strokeCap: StrokeCap.round,
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_finished ? Icons.check_circle_rounded : Icons.timer_outlined,
                                    color: AppPalette.primary, size: 28),
                                const SizedBox(height: 10),
                                Text(
                                  _format(_remaining),
                                  key: const Key('timer-display'),
                                  style: const TextStyle(
                                    fontSize: 39,
                                    fontWeight: FontWeight.w900,
                                    color: AppPalette.ink,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(status, style: const TextStyle(color: AppPalette.muted, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(_timerLabel, textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text('Waktu terhitung: ${_format(Duration(milliseconds: (_selectedMinutes * 60000 - _remaining.inMilliseconds).clamp(0, _selectedMinutes * 60000).toInt()))}',
                        key: const Key('elapsed-display'),
                        style: const TextStyle(color: AppPalette.muted)),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              key: const Key('timer-primary-button'),
                              onPressed: _running ? _pause : (_paused ? _start : (_finished ? null : _start)),
                              icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                              label: Text(_running ? 'Jeda' : _paused ? 'Lanjutkan' : 'Mulai Timer'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            key: const Key('timer-reset-button'),
                            onPressed: (_running || _paused || _finished) ? _reset : null,
                            icon: const Icon(Icons.restart_alt_rounded),
                            label: const Text('Reset'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppPalette.primaryDark,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              side: const BorderSide(color: AppPalette.line),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppPalette.sage.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.lightbulb_outline_rounded, color: AppPalette.ink, size: 20),
                          SizedBox(width: 8),
                          Text('Info & tips timer',
                              style: TextStyle(fontWeight: FontWeight.w800, color: AppPalette.ink)),
                        ],
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Durasi resep adalah perkiraan total memasak, termasuk persiapan. '
                        'Kamu bisa mengatur timer khusus untuk satu tahap, seperti merebus atau memanggang. '
                        'Di Android, izinkan notifikasi agar pengingat bisa muncul saat membuka aplikasi lain. '
                        'Pengingat dapat sedikit terlambat jika perangkat membatasi aktivitas latar belakang.',
                        style: TextStyle(fontSize: 12, height: 1.6, color: AppPalette.ink),
                      ),
                    ],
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

class _TimerIcon extends StatelessWidget {
  const _TimerIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      width: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppPalette.peach,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Icon(Icons.timer_rounded, color: AppPalette.primary, size: 30),
    );
  }
}
