import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/app_state.dart';
import '../widgets/app_bottom_nav.dart';
import '../utils/date_formatters.dart';

class MainDashboardScreen extends StatefulWidget {
  const MainDashboardScreen({super.key});

  @override
  State<MainDashboardScreen> createState() => _MainDashboardScreenState();
}

class _MainDashboardScreenState extends State<MainDashboardScreen> {
  final AppState _appState = AppState.instance;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _appState.processDueSubscriptionCharges();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HomeWarden'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy_outlined),
            onPressed: _showAiAssistantDialog,
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
          IconButton(
            icon: const Icon(Icons.pie_chart_outline),
            onPressed: () => Navigator.pushNamed(context, '/budget'),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Привет, ${_appState.userName}',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _buildCalendar(),
                ),
              ),
              const SizedBox(height: 16),
              _buildNotesBlock(),
              const SizedBox(height: 16),
              ..._buildNotifications().map(_buildNotificationCard),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/add_resource'),
        backgroundColor: const Color(0xFF6366F1),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }

  Widget _buildCalendar() {
    final firstOfMonth = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final startOffset = (firstOfMonth.weekday + 6) % 7;
    final daysInMonth = DateTime(_focusedDay.year, _focusedDay.month + 1, 0).day;
    final totalCells = ((startOffset + daysInMonth) / 7).ceil() * 7;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                setState(() {
                  _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1);
                });
              },
            ),
            Text(
              DateFormat('MMMM yyyy', 'ru').format(_focusedDay),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () {
                setState(() {
                  _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1);
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс']
              .map((day) => SizedBox(
                    width: 40,
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1,
          ),
          itemCount: totalCells,
          itemBuilder: (context, index) {
            final dayNumber = index - startOffset + 1;
            if (dayNumber < 1 || dayNumber > daysInMonth) {
              return const SizedBox.shrink();
            }
            final day = DateTime(_focusedDay.year, _focusedDay.month, dayNumber);
            final hasEvent = _appState.hasEventsOnDay(day);
            final isSelected = DateUtils.isSameDay(day, _selectedDay);

            return InkWell(
              onTap: () => setState(() => _selectedDay = day),
              borderRadius: BorderRadius.circular(8),
              child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF6366F1).withValues(alpha: 0.22)
                    : hasEvent
                        ? const Color(0xFF6366F1).withValues(alpha: 0.12)
                        : null,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    dayNumber.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: hasEvent ? const Color(0xFF6366F1) : null,
                    ),
                  ),
                  if (hasEvent)
                    Positioned(
                      bottom: 4,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              )),
            );
          },
        ),
      ],
    );
  }

  Widget _buildNotesBlock() {
    final notes = _appState.notesForDay(_selectedDay);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Заметки на ${formatRuDate(_selectedDay)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: _showAddNoteDialog,
                  child: const Text('Добавить'),
                ),
              ],
            ),
            if (notes.isEmpty) const Text('Нет заметок'),
            ...notes.map((note) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('• ${note.text}'),
                )),
          ],
        ),
      ),
    );
  }

  List<NotificationItem> _buildNotifications() {
    final items = <NotificationItem>[];
    for (final text in _appState.resourceNotifications()) {
      items.add(NotificationItem(title: text, isUrgent: true, routeName: '/resources'));
    }
    for (final text in _appState.subscriptionNotifications()) {
      items.add(NotificationItem(title: text, isUrgent: false, routeName: '/subscriptions'));
    }
    if (items.isEmpty) {
      items.add(NotificationItem(title: 'Критичных событий нет', isUrgent: false, routeName: '/operations'));
    }
    return items;
  }

  Widget _buildNotificationCard(NotificationItem notification) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: notification.isUrgent ? Colors.red[50] : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(
          notification.isUrgent ? Icons.warning_amber_rounded : Icons.info_outline,
          color: notification.isUrgent ? Colors.red : const Color(0xFF6366F1),
        ),
        title: Text(notification.title),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: () => Navigator.pushNamed(context, notification.routeName),
      ),
    );
  }

  void _showAddNoteDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новая заметка'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Что нужно сделать?'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                _appState.addNote(_selectedDay, text);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showAiAssistantDialog() {
    final tips = _appState.aiAssistantTips();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ИИ-ассистент HomeWarden'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: tips.map((tip) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('• $tip'),
            )).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно')),
        ],
      ),
    );
  }
}

class NotificationItem {
  final String title;
  final bool isUrgent;
  final String routeName;
  NotificationItem({required this.title, required this.isUrgent, required this.routeName});
}