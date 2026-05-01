import 'package:flutter/material.dart';
import '../data/app_state.dart';
import 'add_resource_screen.dart';
import '../widgets/app_bottom_nav.dart';
import '../utils/date_formatters.dart';

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key});

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  final AppState _appState = AppState.instance;
  String _searchQuery = '';
  String _selectedCategory = 'Все';

  List<String> get _categories => ['Все', ...{
    ..._appState.resources.map((resource) => resource.category),
    'Продукты',
    'Бытовая химия',
    'Товары для дома',
  }];

  List<ResourceItem> get _filteredResources {
    return _appState.resources.where((r) {
      final matchesSearch = r.name.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == 'Все' || r.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ресурсы'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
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
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Поиск...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filteredResources.length,
                itemBuilder: (context, index) {
                  final resource = _filteredResources[index];
                  final isCritical = resource.quantity <= resource.criticalLevel;
                  final forecast = _appState.forecastResourceEndDate(resource);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: isCritical ? Colors.red[50] : null,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      title: Text(resource.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Категория: ${resource.category}'),
                          Text('В наличии: ${resource.quantity.toStringAsFixed(2)} ${resource.unit}'),
                          Text('Критический уровень: ${resource.criticalLevel} ${resource.unit}'),
                          Text(
                            forecast == null
                                ? 'Прогноз: недостаточно истории'
                                : 'Прогноз окончания: ${formatRuDate(forecast)}',
                          ),
                          Text(
                            resource.expiryDate == null
                                ? 'Срок годности: не указан'
                                : 'Срок годности: ${formatRuDate(resource.expiryDate!)}',
                          ),
                        ],
                      ),
                      trailing: isCritical ? const Icon(Icons.warning, color: Colors.red) : null,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddResourceScreen(resourceId: resource.id),
                        ),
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
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddResourceScreen()),
        ),
        backgroundColor: const Color(0xFF6366F1),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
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
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showReceiptImportDialog();
            },
            child: const Text('Считать чек (ИИ)'),
          ),
        ],
      ),
    );
  }

  void _showReceiptImportDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Импорт из чека'),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Пример:\nМолоко 1\nГречка 2',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              _appState.importReceiptText(controller.text);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Чек обработан, позиции добавлены')),
              );
            },
            child: const Text('Импортировать'),
          ),
        ],
      ),
    );
  }
}