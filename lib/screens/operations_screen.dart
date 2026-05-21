import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_top_actions.dart';
import '../utils/date_formatters.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  final AppState _appState = AppState.instance;

  String _filterType = 'Все'; // Все, Доходы, Расходы

  double get _totalIncome => _appState.totalIncome();
  double get _totalExpense => _appState.totalExpense();
  double get _balance => _appState.balance();

  @override
  void initState() {
    super.initState();
    _appState.processDueSubscriptionCharges();
  }

  List<FinanceOperation> get _filteredTransactions {
    if (_filterType == 'Доходы') return _appState.operations.where((t) => t.isIncome).toList();
    if (_filterType == 'Расходы') return _appState.operations.where((t) => !t.isIncome).toList();
    return _appState.operations;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Операции', style: TextStyle(fontSize: 18)),
        backgroundColor: Colors.grey[850],
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        actionsIconTheme: const IconThemeData(size: 22),
        actions: AppTopActions.build(context),
      ),
      body: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) => Column(
          children: [
          // Карточка с итогами
          Container(
            color: Colors.grey[850],
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatCard('Доходы', _totalIncome, Colors.green),
                    _buildStatCard('Расходы', _totalExpense, Colors.red),
                    _buildStatCard('Баланс', _balance, const Color(0xFF6366F1)),
                  ],
                ),
              ],
            ),
          ),
          // Фильтры
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Тип операции:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: const [
                    ButtonSegment(value: 'Все', label: Text('Все')),
                    ButtonSegment(value: 'Доходы', label: Text('Доходы')),
                    ButtonSegment(
                      value: 'Расходы',
                      label: Text('Расходы', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  selected: <String>{_filterType},
                  onSelectionChanged: (set) => setState(() => _filterType = set.first),
                ),
              ],
            ),
          ),
          // Список операций
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filteredTransactions.length,
              itemBuilder: (context, index) {
                final t = _filteredTransactions[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: t.isIncome ? Colors.green[100] : Colors.red[100],
                      child: Icon(
                        t.isIncome ? Icons.trending_up : Icons.trending_down,
                        color: t.isIncome ? Colors.green : Colors.red,
                      ),
                    ),
                    title: Text(
                      t.category,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(t.description),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${t.isIncome ? '+' : '-'} ${t.amount.toStringAsFixed(0)} ₽',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: t.isIncome ? Colors.green : Colors.red,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              formatRuDate(t.date),
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          tooltip: 'Удалить',
                          onPressed: () => _showDeleteOperationDialog(t),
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
        onPressed: () => _showAddTransactionDialog(),
        backgroundColor: Colors.grey[850],
        child: const Icon(Icons.add, color: Colors.white),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }

  Widget _buildStatCard(String title, double amount, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              '${amount.toStringAsFixed(0)} ₽',
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteOperationDialog(FinanceOperation operation) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить операцию'),
        content: Text(
          'Удалить ${operation.isIncome ? 'доход' : 'расход'} '
          '«${operation.category}» на ${operation.amount.toStringAsFixed(0)} ₽?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              _appState.removeOperation(operation.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Операция удалена')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showAddTransactionDialog() {
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isIncome = true;
    String category = _appState.incomeCategories.first;
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text('Добавить операцию'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('💰 Доход')),
                      ButtonSegment(value: false, label: Text('💸 Расход')),
                    ],
                    selected: {isIncome},
                    onSelectionChanged: (set) {
                      setStateDialog(() {
                        isIncome = set.first;
                        final categories = isIncome
                            ? _appState.incomeCategories
                            : _appState.expenseCategories;
                        category = categories.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Сумма', prefixText: '₽ '),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'Категория'),
                    items: (isIncome ? _appState.incomeCategories : _appState.expenseCategories)
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (v) => setStateDialog(() => category = v!),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _showAddCategoryDialog(
                        context: ctx,
                        isIncome: isIncome,
                        onCategoryAdded: (value) {
                          setStateDialog(() => category = value);
                        },
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить категорию'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: ctx,
                        locale: const Locale('ru', 'RU'),
                        initialDate: selectedDate,
                        firstDate: DateTime(2025),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) setStateDialog(() => selectedDate = date);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Дата'),
                      child: Text(formatRuDate(selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Описание'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
              TextButton(
                onPressed: () {
                  if (amountCtrl.text.isNotEmpty) {
                    _appState.addOperation(
                      FinanceOperation(
                        id: DateTime.now().toString(),
                        isIncome: isIncome,
                        amount: double.parse(amountCtrl.text),
                        category: category,
                        date: selectedDate,
                        description: descCtrl.text.isEmpty ? 'Без описания' : descCtrl.text,
                      ),
                    );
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

  void _showAddCategoryDialog({
    required BuildContext context,
    required bool isIncome,
    required ValueChanged<String> onCategoryAdded,
  }) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isIncome ? 'Новая категория дохода' : 'Новая категория расхода'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Название категории',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              _appState.addFinanceCategory(isIncome: isIncome, category: value);
              onCategoryAdded(value);
              Navigator.pop(ctx);
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }
}