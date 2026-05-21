import 'package:flutter/material.dart';

import '../data/app_state.dart';

/// Кнопки ИИ-ассистент, Профиль и Бюджет — одинаково на всех экранах.
class AppTopActions {
  static List<Widget> build(
    BuildContext context, {
    List<Widget>? leading,
    bool showBudget = true,
    bool showProfile = true,
    bool showAi = true,
  }) {
    final actions = <Widget>[
      ...?leading,
      if (showAi) _compactIcon(
        icon: Icons.smart_toy_outlined,
        tooltip: 'ИИ-ассистент',
        onPressed: () => showAiAssistant(context),
      ),
      if (showProfile)
        _compactIcon(
          icon: Icons.account_circle_outlined,
          tooltip: 'Профиль',
          onPressed: () => Navigator.pushNamed(context, '/profile'),
        ),
      if (showBudget)
        _compactIcon(
          icon: Icons.pie_chart_outline,
          tooltip: 'Бюджет',
          onPressed: () => Navigator.pushNamed(context, '/budget'),
        ),
    ];
    return actions;
  }

  static Widget _compactIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      icon: Icon(icon, size: 22),
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
    );
  }

  static void showAiAssistant(BuildContext context) {
    final tips = AppState.instance.aiAssistantTips();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ИИ-ассистент HomeWarden'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: tips
                  .map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('• $tip'),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно')),
        ],
      ),
    );
  }
}
