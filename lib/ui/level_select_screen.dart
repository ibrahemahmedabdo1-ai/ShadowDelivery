import 'package:flutter/material.dart';

import '../core/app_services.dart';
import '../core/strings.dart';
import 'game_screen.dart';
import 'widgets.dart';

class LevelSelectScreen extends StatelessWidget {
  const LevelSelectScreen({super.key, required this.app});
  final AppServices app;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 44,
        title: Text(S.of(context, 'levels'), style: const TextStyle(color: kCyan, fontWeight: FontWeight.w800)),
        iconTheme: const IconThemeData(color: kCyan),
        actions: [
          ListenableBuilder(
            listenable: app.progress,
            builder: (c, _) => Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Center(child: Text('★ ${app.progress.data.totalStars} / ${app.levels.length * 3}', style: const TextStyle(color: Color(0xFFFFC857)))),
            ),
          ),
        ],
      ),
      extendBodyBehindAppBar: false,
      body: NightBackground(
        child: Column(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: app.progress,
                builder: (context, _) {
                  final data = app.progress.data;
                  return GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 96, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.05),
                    itemCount: app.levels.length,
                    itemBuilder: (context, i) {
                      final id = i + 1;
                      final open = data.isUnlocked(id);
                      final boss = app.levels[i].boss;
                      final color = boss ? const Color(0xFFFF4D8D) : kCyan;
                      return GestureDetector(
                        onTap: open
                            ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GameScreen(app: app, levelId: id)))
                            : null,
                        child: Opacity(
                          opacity: open ? 1 : 0.4,
                          child: Container(
                            decoration: BoxDecoration(
                              color: color.withAlpha(30),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: color, width: boss ? 2 : 1.2),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                open
                                    ? Text('$id', style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800))
                                    : const Icon(Icons.lock_rounded, color: Colors.white54),
                                const SizedBox(height: 2),
                                StarRow(stars: data.starsFor(id), size: 14),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            app.ads.banner(),
          ],
        ),
      ),
    );
  }
}
