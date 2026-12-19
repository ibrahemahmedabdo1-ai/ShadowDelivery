import 'package:flutter/material.dart';

import '../core/app_services.dart';
import '../core/strings.dart';
import 'game_screen.dart';
import 'level_select_screen.dart';
import 'widgets.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, required this.app});
  final AppServices app;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: NightBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(S.of(context, 'title'),
                            style: const TextStyle(
                                color: kCyan,
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                shadows: [Shadow(color: kCyan, blurRadius: 18), Shadow(color: kViolet, blurRadius: 30)])),
                        const SizedBox(height: 18),
                        ListenableBuilder(
                          listenable: app.progress,
                          builder: (context, _) => NeonButton(
                            label: S.of(context, 'play'),
                            icon: Icons.play_arrow_rounded,
                            onPressed: () {
                              final id = app.progress.data.highestUnlocked.clamp(1, app.levels.length);
                              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GameScreen(app: app, levelId: id)));
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        NeonButton(
                          label: S.of(context, 'levels'),
                          icon: Icons.grid_view_rounded,
                          color: kViolet,
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LevelSelectScreen(app: app))),
                        ),
                        const SizedBox(height: 10),
                        NeonButton(
                          label: S.of(context, 'settings'),
                          icon: Icons.settings_rounded,
                          color: kBlue,
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(app: app))),
                        ),
                        const SizedBox(height: 12),
                        Text(S.of(context, 'tutorial'), style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
              app.ads.banner(),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.app});
  final AppServices app;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        toolbarHeight: 44,
        iconTheme: const IconThemeData(color: kCyan),
        title: Text(S.of(context, 'settings'), style: const TextStyle(color: kCyan, fontWeight: FontWeight.w800)),
      ),
      body: NightBackground(
        child: ListenableBuilder(
          listenable: app.settings,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassPanel(
                child: ListTile(
                  title: Text(S.of(context, 'language'), style: const TextStyle(color: Colors.white)),
                  trailing: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ar', label: Text('العربية')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {app.settings.lang},
                    onSelectionChanged: (s) => app.settings.setLang(s.first),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              GlassPanel(
                child: SwitchListTile(
                  title: Text(S.of(context, 'ads'), style: const TextStyle(color: Colors.white)),
                  subtitle: Text(S.of(context, 'adsHint'), style: const TextStyle(color: Colors.white54)),
                  value: app.settings.adsEnabled,
                  onChanged: (v) {
                    app.settings.setAdsEnabled(v);
                    app.ads.enabled = v;
                  },
                ),
              ),
              const SizedBox(height: 10),
              FutureBuilder<bool>(
                future: app.ads.privacyOptionsRequired(),
                builder: (context, snap) => snap.data == true
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NeonButton(label: S.of(context, 'privacy'), color: kBlue, onPressed: app.ads.showPrivacyOptions),
                      )
                    : const SizedBox.shrink(),
              ),
              NeonButton(
                label: S.of(context, 'reset'),
                color: const Color(0xFFFF5577),
                icon: Icons.delete_outline_rounded,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      content: Text(S.of(c, 'resetConfirm')),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(S.of(c, 'cancel'))),
                        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(S.of(c, 'ok'))),
                      ],
                    ),
                  );
                  if (ok == true) await app.progress.reset();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
