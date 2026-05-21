import 'package:flutter/material.dart';
import '../data/app_state.dart';
import 'add_resource_screen.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_top_actions.dart';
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
        title: const Text('Ресурсы', style: TextStyle(fontSize: 18)),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        centerTitle: false,
        actionsIconTheme: const IconThemeData(size: 22),
        actions: AppTopActions.build(context),
      ),
      body: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Поиск...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Категория:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _showReceiptImportDialog,
                        icon: const Icon(Icons.receipt_long, size: 18),
                        label: const Text('Считать чек'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((cat) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(cat),
                            selected: _selectedCategory == cat,
                            onSelected: (_) => setState(() => _selectedCategory = cat),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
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
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isCritical)
                            const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: Icon(Icons.warning, color: Colors.red),
                            ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            tooltip: 'Удалить',
                            onPressed: () => _showDeleteResourceDialog(resource),
                          ),
                        ],
                      ),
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

  void _showDeleteResourceDialog(ResourceItem resource) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить ресурс'),
        content: Text('Вы уверены, что хотите удалить «${resource.name}»?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              _appState.removeResource(resource.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Ресурс удален')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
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