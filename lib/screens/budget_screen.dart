import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../widgets/app_top_actions.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final AppState _appState = AppState.instance;

  double get _totalPlanned => _appState.budgetPlan.values.fold(0, (sum, v) => sum + v);
  double get _totalSpent => _appState.budgetPlan.keys.fold(0, (sum, c) => sum + _appState.spentByCategory(c));
  double get _remaining => _totalPlanned - _totalSpent;
  double get _income => _appState.totalIncome();
  double get _canPlanMore => (_income - _totalPlanned).clamp(double.negativeInfinity, double.infinity);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Бюджет', style: TextStyle(fontSize: 18)),
        backgroundColor: Colors.grey[850],
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        actionsIconTheme: const IconThemeData(size: 22),
        actions: AppTopActions.build(
          context,
          leading: [
            IconButton(
              onPressed: _showCalculationsHelp,
              icon: const Icon(Icons.help_outline, size: 22),
              tooltip: 'Как считаются показатели',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ],
          showBudget: false,
        ),
      ),
      body: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) => Column(
          children: [
          // Общая статистика
          Container(
            color: Colors.grey[850],
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildBudgetStat('Планируется', _totalPlanned, Colors.white70),
                    _buildBudgetStat('Потрачено', _totalSpent, Colors.orange),
                    _buildBudgetStat('Осталось', _remaining, Colors.green),
                  ],
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: _totalPlanned <= 0 ? 0 : (_totalSpent / _totalPlanned).clamp(0.0, 1.0),
                  backgroundColor: Colors.grey[700],
                  color: _remaining > 0 ? Colors.green : Colors.red,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Доходы: ${_income.toStringAsFixed(0)} ₽',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _canPlanMore >= 0
                            ? 'Можно еще запланировать: ${_canPlanMore.toStringAsFixed(0)} ₽'
                            : 'План превышает доходы на ${(-_canPlanMore).toStringAsFixed(0)} ₽',
                        style: TextStyle(
                          color: _canPlanMore >= 0 ? Colors.greenAccent : Colors.orangeAccent,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Список категорий
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _appState.budgetPlan.length,
              itemBuilder: (context, index) {
                final entry = _appState.budgetPlan.entries.elementAt(index);
                final spent = _appState.spentByCategory(entry.key);
                final planned = entry.value;
                final remain = planned - spent;
                final percent = planned <= 0 ? 0.0 : spent / planned;
                final isOver = spent > planned;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${spent.toStringAsFixed(0)} / ${planned.toStringAsFixed(0)} ₽',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: isOver ? Colors.red : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: percent.clamp(0.0, 1.0),
                          backgroundColor: Colors.grey[200],
                          color: isOver ? Colors.red : const Color(0xFF6366F1),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Осталось: ${remain.toStringAsFixed(0)} ₽',
                          style: TextStyle(
                            fontSize: 13,
                            color: remain >= 0 ? Colors.green[700] : Colors.red[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (isOver)
                          Text(
                            'Превышение на ${(spent - planned).toStringAsFixed(0)} ₽',
                            style: const TextStyle(color: Colors.red, fontSize: 12),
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
        onPressed: _showBudgetActions,
        backgroundColor: Colors.grey[850],
        child: const Icon(Icons.tune, color: Colors.white),
      ),
    );
  }

  Widget _buildBudgetStat(String title, double amount, Color? color) {
    return Expanded(
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            '${amount.toStringAsFixed(0)} ₽',
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ],
      ),
    );
  }

  void _showEditBudgetDialog() {
    final categories = _appState.budgetPlan.keys.toList();
    final controllers = categories
        .map((category) => TextEditingController(text: _appState.budgetPlan[category]!.toStringAsFixed(0)))
        .toList();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Редактировать бюджет'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(categories.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: controllers[i],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: categories[i],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              setState(() {
                for (int i = 0; i < categories.length; i++) {
                  final parsed = double.tryParse(controllers[i].text);
                  if (parsed != null && parsed > 0) {
                    _appState.updateBudgetPlan(categories[i], parsed);
                  }
                }
              });
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showBudgetActions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Изменить план по категориям'),
              onTap: () {
                Navigator.pop(ctx);
                _showEditBudgetDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Добавить новую категорию'),
              onTap: () {
                Navigator.pop(ctx);
                _showAddBudgetCategoryDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Как считаются показатели'),
              onTap: () {
                Navigator.pop(ctx);
                _showCalculationsHelp();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBudgetCategoryDialog() {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новая категория бюджета'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Категория',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'План (₽)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              final category = nameController.text.trim();
              final planned = double.tryParse(amountController.text.trim());
              if (category.isEmpty || planned == null || planned < 0) return;
              _appState.addFinanceCategory(isIncome: false, category: category);
              _appState.updateBudgetPlan(category, planned);
              Navigator.pop(ctx);
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  void _showCalculationsHelp() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Как считается бюджет'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Планируется = сумма всех лимитов категорий.'),
            SizedBox(height: 8),
            Text('Потрачено = сумма всех операций-расходов по этим категориям.'),
            SizedBox(height: 8),
            Text('Осталось = Планируется - Потрачено.'),
            SizedBox(height: 8),
            Text('Связь с доходами: приложение показывает, не превышает ли общий план сумму доходов.'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно')),
        ],
      ),
    );
  }
}