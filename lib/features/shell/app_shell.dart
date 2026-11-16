import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class _Tab {
  const _Tab(this.label, this.icon, this.iconOn);
  final String label;
  final IconData icon;
  final IconData iconOn;
}

const _tabs = [
  _Tab('Fil', Icons.forum_outlined, Icons.forum_rounded),
  _Tab('Éducation', Icons.school_outlined, Icons.school_rounded),
  _Tab('BD', Icons.auto_stories_outlined, Icons.auto_stories_rounded),
  _Tab('Alerte', Icons.campaign_outlined, Icons.campaign_rounded),
  _Tab('Profil', Icons.person_outline_rounded, Icons.person_rounded),
];

/// Coque de l'application : 5 onglets (Fil / Éducation / BD / Alerte / Profil).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Retour système : revient au Fil avant de quitter l'application.
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: _NavBar(
          index: shell.currentIndex,
          onTap: (i) {
            ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
            shell.goBranch(i, initialLocation: i == shell.currentIndex);
          },
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final g = context.gn;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Material(
          color: g.navBg,
          elevation: 6,
          shadowColor: Colors.black45,
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == index,
                      label: _tabs[i].label,
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => onTap(i),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          decoration: BoxDecoration(
                            color: i == index
                                ? g.navActiveBg
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                i == index ? _tabs[i].iconOn : _tabs[i].icon,
                                size: 23,
                                color: i == index ? g.navActiveFg : g.navFg,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _tabs[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: i == index ? g.navActiveFg : g.navFg,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
