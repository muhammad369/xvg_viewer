import 'package:cupertino_ui/cupertino_ui.dart';
// macos_ui 2.2.2 uses the Flutter SDK's ThemeMode type.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_state_controller/state_controller.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Appearance extends StateController {
  static const _key = 'appearance.theme';
  final Rx<ThemeMode> mode;
  Appearance._(ThemeMode initial) : mode = Rx(initial);

  static Future<Appearance> load() async {
    try {
      final value = (await SharedPreferences.getInstance()).getString(_key);
      return Appearance._(
        ThemeMode.values.firstWhere(
          (item) => item.name == value,
          orElse: () => ThemeMode.system,
        ),
      );
    } on Exception {
      return Appearance._(ThemeMode.system);
    }
  }

  Future<bool> select(ThemeMode next) async {
    mode.value = next;
    try {
      final preferences = await SharedPreferences.getInstance();
      return await preferences.setString(_key, next.name);
    } on Exception {
      return false;
    }
  }

  @override
  void onInit(BuildContext context) {}
  @override
  void onReady(BuildContext context) {}
  @override
  void onClose() => mode.close();
}

extension on ThemeMode {
  String get label => switch (this) {
    ThemeMode.system => 'System',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };
  IconData get icon => switch (this) {
    ThemeMode.system => CupertinoIcons.circle_lefthalf_fill,
    ThemeMode.light => CupertinoIcons.sun_max,
    ThemeMode.dark => CupertinoIcons.moon,
  };
}

ToolBarPullDownButton appearanceMenu(
  Appearance appearance,
  VoidCallback saveFailed,
) {
  final current = appearance.mode.value;
  return ToolBarPullDownButton(
    label: 'Theme',
    tooltipMessage: 'Theme: ${current.label}',
    icon: current.icon,
    items: [
      for (final choice in ThemeMode.values)
        MacosPulldownMenuItem(
          label: choice.label,
          title: Row(
            children: [
              SizedBox(
                width: 22,
                child: choice == current
                    ? const MacosIcon(CupertinoIcons.checkmark, size: 14)
                    : null,
              ),
              Text(choice.label),
            ],
          ),
          onTap: () async {
            if (!await appearance.select(choice)) saveFailed();
          },
        ),
    ],
  );
}
