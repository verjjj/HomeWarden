import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../widgets/app_bottom_nav.dart';
import '../utils/date_formatters.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  final AppState _appState = AppState.instance;

  String _selectedCategory = 'Все';
  final List<String> _categories = ['Все', 'Развлечения', 'Полезное', 'Образование'];

  List<SubscriptionItem> get _filteredSubscriptions {
    if (_selectedCategory == 'Все') return _appState.subscriptions;
    return _appState.subscriptions.where((s) => s.category == _selectedCategory).toList();
  }

  @override
  void initState() {
    super.initState();
    _appState.processDueSubscriptionCharges();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Подписки'),
        backgroundColor: Colors.grey[850],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) => Column(
          children: [
          // Статистика сверху
          Container(
            color: Colors.grey[850],
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Всего в месяц:',
                      style: TextStyle(color: Colors.white70),
                    ),
                    Text(
                      '${_appState.subscriptions.where((s) => !s.isPaused).fold(0.0, (sum, s) => sum + s.price).toStringAsFixed(0)} ₽',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Активных подписок:',
                      style: TextStyle(color: Colors.white70),
                    ),
                    Text(
                      '${_appState.subscriptions.where((s) => !s.isPaused).length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Список подписок
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredSubscriptions.length,
              itemBuilder: (context, index) {
                final sub = _filteredSubscriptions[index];
                final daysLeft = sub.nextBilling.difference(DateTime.now()).inDays;
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  sub.name[0],
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sub.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    sub.category,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${sub.price.toStringAsFixed(0)} ₽',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6366F1),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.event, size: 16, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              'След. списание: ${_formatDate(sub.nextBilling)}',
                              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                            ),
                            if (daysLeft <= 3 && daysLeft >= 0) ...[
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'через $daysLeft дн.',
                                  style: const TextStyle(fontSize: 12, color: Colors.orange),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  _appState.toggleSubscriptionPause(sub.id);
                                },
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.grey),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                child: Text(sub.isPaused ? 'Возобновить' : 'На паузу'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton(
                              onPressed: () => _showDeleteDialog(sub),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                foregroundColor: Colors.red,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: const Text('Удалить'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSubscriptionDialog(),
        backgroundColor: Colors.grey[850],
        child: const Icon(Icons.add, color: Colors.white),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Категория'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _categories.map((cat) {
            return RadioListTile<String>(
              title: Text(cat),
              value: cat,
              groupValue: _selectedCategory,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategory = value);
                  Navigator.pop(ctx);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showDeleteDialog(SubscriptionItem sub) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить подписку'),
        content: Text('Вы уверены, что хотите удалить "${sub.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              _appState.removeSubscription(sub.id);
              Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showAddSubscriptionDialog() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    String category = 'Развлечения';
    DateTime? nextDate;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text('Добавить подписку'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Название'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'Категория'),
                    items: const [
                      DropdownMenuItem(value: 'Развлечения', child: Text('Развлечения')),
                      DropdownMenuItem(value: 'Полезное', child: Text('Полезное')),
                      DropdownMenuItem(value: 'Образование', child: Text('Образование')),
                    ],
                    onChanged: (v) => setStateDialog(() => category = v!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Стоимость (₽)'),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: ctx,
                        locale: const Locale('ru', 'RU'),
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) setStateDialog(() => nextDate = date);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Дата списания'),
                      child: Text(nextDate == null ? 'Не выбрана' : _formatDate(nextDate!)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
              TextButton(
                onPressed: () {
                  if (nameCtrl.text.isNotEmpty && priceCtrl.text.isNotEmpty && nextDate != null) {
                    setState(() {
                      _appState.addSubscription(
                        SubscriptionItem(
                          id: DateTime.now().microsecondsSinceEpoch.toString(),
                          name: nameCtrl.text,
                          category: category,
                          price: double.parse(priceCtrl.text),
                          periodMonths: 1,
                          nextBilling: nextDate!,
                        ),
                      );
                    });
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Добавить'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    return formatRuDate(date);
  }
}