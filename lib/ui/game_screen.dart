import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_services.dart';
import '../core/strings.dart';
import '../game/shadow_game.dart';
import '../logic/level_model.dart';
import '../logic/sim.dart';
import 'hud.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.app, required this.levelId});
  final AppServices app;
  final int levelId;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late LevelConfig level;
  late ShadowGame game;
  final FocusNode _focus = FocusNode();
  int _gen = 0;
  bool _paused = false;
  bool _busy = false;
  bool _showResult = false;
  SimStatus _status = SimStatus.playing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    level = widget.app.levels[widget.levelId - 1];
    game = _newGame();
  }

  ShadowGame _newGame() => ShadowGame(level: level, onStatus: _onStatus);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focus.dispose();
    game.pauseEngine();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _status == SimStatus.playing && !_paused) _setPaused(true);
  }

  void _setPaused(bool v) {
    if (_status != SimStatus.playing) return;
    setState(() => _paused = v);
    if (v) {
      game.pauseEngine();
    } else {
      game.resumeEngine();
    }
  }

  Future<void> _onStatus(SimStatus s) async {
    if (!mounted) return;
    if (s == SimStatus.complete) {
      final sim = game.sim;
      await widget.app.progress.record(level.id, sim.stars, sim.score);
      setState(() => _status = s);
      await widget.app.ads.maybeShowInterstitialAfterLevel();
      if (mounted) setState(() => _showResult = true);
    } else {
      setState(() {
        _status = s;
        _showResult = s == SimStatus.failed;
      });
    }
  }

  void _restart() {
    setState(() {
      game = _newGame();
      _gen++;
      _paused = false;
      _showResult = false;
      _status = SimStatus.playing;
    });
  }

  void _next() {
    if (level.id >= widget.app.levels.length) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => GameScreen(app: widget.app, levelId: level.id + 1)));
  }

  Future<void> _continueWithAd() async {
    if (_busy) return;
    setState(() => _busy = true);
    final earned = await widget.app.ads.showRewarded();
    if (!mounted) return;
    setState(() => _busy = false);
    if (earned && game.sim.grantContinue()) {
      setState(() {
        _status = SimStatus.playing;
        _showResult = false;
      });
    } else if (!earned) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context, 'adNotReady'))));
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.arrowUp) {
      game.jump();
    } else if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyS) {
      game.slide();
    } else if (k == LogicalKeyboardKey.shiftLeft || k == LogicalKeyboardKey.keyD) {
      game.dash();
    } else if (k == LogicalKeyboardKey.escape) {
      _setPaused(!_paused);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final title = '${S.of(context, 'level')} ${level.id}${level.boss ? ' • ${S.of(context, 'boss')}' : ''}';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_status == SimStatus.playing) {
          _setPaused(!_paused);
        } else {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: kBg,
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GameWidget<ShadowGame>(key: ValueKey(_gen), game: game),
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) => game.jump(),
                ),
              ),
              HudLayer(game: game, title: title, onPause: () => _setPaused(true)),
              Directionality(
                textDirection: TextDirection.ltr,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        RoundControl(icon: Icons.directions_run_rounded, onDown: game.dash),
                        const Spacer(),
                        RoundControl(icon: Icons.south_rounded, onDown: game.slide, color: kViolet),
                      ],
                    ),
                  ),
                ),
              ),
              if (_paused) _pausePanel(context),
              if (_showResult && _status == SimStatus.complete) _completePanel(context),
              if (_showResult && _status == SimStatus.failed) _failedPanel(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scrim(Widget child) => Positioned.fill(
        child: Container(
          color: const Color(0xAA000000),
          alignment: Alignment.center,
          child: SingleChildScrollView(child: GlassPanel(padding: const EdgeInsets.all(20), radius: 20, child: child)),
        ),
      );

  Widget _pausePanel(BuildContext context) => _scrim(Column(mainAxisSize: MainAxisSize.min, children: [
        Text(S.of(context, 'paused'), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        NeonButton(label: S.of(context, 'resume'), icon: Icons.play_arrow_rounded, onPressed: () => _setPaused(false)),
        const SizedBox(height: 10),
        NeonButton(label: S.of(context, 'restart'), icon: Icons.replay_rounded, color: kViolet, onPressed: _restart),
        const SizedBox(height: 10),
        NeonButton(label: S.of(context, 'levels'), icon: Icons.grid_view_rounded, color: kBlue, onPressed: () => Navigator.of(context).pop()),
        const SizedBox(height: 10),
        widget.app.ads.banner(),
      ]));

  Widget _completePanel(BuildContext context) {
    final sim = game.sim;
    final best = widget.app.progress.data.bestFor(level.id);
    return _scrim(Column(mainAxisSize: MainAxisSize.min, children: [
      Text(S.of(context, 'complete'), style: const TextStyle(color: kCyan, fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      StarRow(stars: sim.stars, size: 34),
      const SizedBox(height: 8),
      Text('${S.of(context, 'score')}: ${sim.score}', style: const TextStyle(color: Colors.white, fontSize: 18)),
      Text('${S.of(context, 'timeBonus')}: +${sim.bonus}', style: const TextStyle(color: Color(0xFFFFC857))),
      Text('${S.of(context, 'best')}: $best', style: const TextStyle(color: Color(0xAAFFFFFF))),
      const SizedBox(height: 14),
      Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
        NeonButton(label: S.of(context, 'next'), icon: Icons.skip_next_rounded, onPressed: _next),
        NeonButton(label: S.of(context, 'restart'), icon: Icons.replay_rounded, color: kViolet, onPressed: _restart),
        NeonButton(label: S.of(context, 'levels'), icon: Icons.grid_view_rounded, color: kBlue, onPressed: () => Navigator.of(context).pop()),
      ]),
      const SizedBox(height: 10),
      widget.app.ads.banner(),
    ]));
  }

  Widget _failedPanel(BuildContext context) {
    final sim = game.sim;
    final reason = sim.failReason == FailReason.timeout ? S.of(context, 'timeout') : S.of(context, 'noLives');
    return _scrim(Column(mainAxisSize: MainAxisSize.min, children: [
      Text(S.of(context, 'failed'), style: const TextStyle(color: Color(0xFFFF5577), fontSize: 24, fontWeight: FontWeight.w800)),
      Text(reason, style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 14),
      if (!sim.continueUsed && widget.app.ads.rewardedReady)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: NeonButton(
              label: S.of(context, 'continueAd'),
              icon: Icons.ondemand_video_rounded,
              color: const Color(0xFFFFC857),
              onPressed: _busy ? null : _continueWithAd),
        ),
      Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
        NeonButton(label: S.of(context, 'restart'), icon: Icons.replay_rounded, onPressed: _restart),
        NeonButton(label: S.of(context, 'levels'), icon: Icons.grid_view_rounded, color: kBlue, onPressed: () => Navigator.of(context).pop()),
      ]),
    ]));
  }
}
