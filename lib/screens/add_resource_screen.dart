import 'package:flutter/material.dart';
import 'package:hwversion3/hwversion3.dart';
import '../data/app_state.dart';
import '../widgets/app_top_actions.dart';
import '../utils/date_formatters.dart';

class AddResourceScreen extends StatefulWidget {
  const AddResourceScreen({super.key, this.resourceId});
  final String? resourceId;

  @override
  State<AddResourceScreen> createState() => _AddResourceScreenState();
}

class _AddResourceScreenState extends State<AddResourceScreen> {
  final AppState _appState = AppState.instance;
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _criticalController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _actionAmountController = TextEditingController(text: '1');

  String _selectedCategory = 'Продукты';
  String _selectedUnit = 'шт';
  DateTime? _expiryDate;

  final List<String> _categories = ['Продукты', 'Бытовая химия', 'Товары для дома'];
  final List<String> _units = ['шт', 'кг', 'л', 'мл', 'г'];

  ResourceItem? get _editingResource {
    final id = widget.resourceId;
    if (id == null) return null;
    return _appState.findResourceById(id);
  }

  @override
  void initState() {
    super.initState();
    final resource = _editingResource;
    if (resource != null) {
      _nameController.text = resource.name;
      _quantityController.text = resource.quantity.toString();
      _criticalController.text = resource.criticalLevel.toString();
      _selectedCategory = resource.category;
      _selectedUnit = resource.unit;
      _expiryDate = resource.expiryDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _criticalController.dispose();
    _descriptionController.dispose();
    _actionAmountController.dispose();
    super.dispose();
  }

  bool _validateFields() {
    final name = _nameController.text.trim();
    final quantity = double.tryParse(_quantityController.text);
    final critical = double.tryParse(_criticalController.text);

    if (name.isEmpty || quantity == null || critical == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните название, количество и критический уровень')),
      );
      return false;
    }
    return true;
  }

  void _confirmDeleteResource() {
    final id = widget.resourceId;
    if (id == null) return;
    final name = _nameController.text.trim();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить ресурс'),
        content: Text('Вы уверены, что хотите удалить «$name»?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              _appState.removeResource(id);
              Navigator.pop(ctx);
              Navigator.pop(context);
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

  void _handleAdd() {
    if (!_validateFields()) return;
    _appState.upsertResource(
      id: widget.resourceId,
      name: _nameController.text.trim(),
      category: _selectedCategory,
      unit: _selectedUnit,
      quantity: double.parse(_quantityController.text),
      criticalLevel: double.parse(_criticalController.text),
      expiryDate: _expiryDate,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.resourceId == null ? 'Ресурс добавлен' : 'Ресурс обновлен')),
    );
    Navigator.pop(context);
  }

  void _handleSubtract() {
    final resource = _editingResource;
    final amount = double.tryParse(_actionAmountController.text);
    if (resource == null || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Откройте существующий ресурс и введите корректное количество')),
      );
      return;
    }
    _appState.applyResourceOperation(
      resourceId: resource.id,
      type: ResourceOperationType.consume,
      amount: amount,
    );
    setState(() => _quantityController.text = resource.quantity.toStringAsFixed(2));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Расход записан')),
    );
  }

  Future<void> _openReceiptCamera() async {
    final text = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ReceiptCameraScreen()),
    );
    if (!mounted || text == null || text.trim().isEmpty) return;

    _appState.importReceiptText(text);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Позиции из чека добавлены в ресурсы')),
    );
    Navigator.pop(context);
  }

  void _handleReplenish() {
    final resource = _editingResource;
    final amount = double.tryParse(_actionAmountController.text);
    if (resource == null || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Откройте существующий ресурс и введите корректное количество')),
      );
      return;
    }
    _appState.applyResourceOperation(
      resourceId: resource.id,
      type: ResourceOperationType.replenish,
      amount: amount,
    );
    setState(() => _quantityController.text = resource.quantity.toStringAsFixed(2));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Пополнение записано')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить ресурс', style: TextStyle(fontSize: 18)),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        centerTitle: false,
        actionsIconTheme: const IconThemeData(size: 22),
        actions: AppTopActions.build(context),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Название
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Название',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            // Категория (Dropdown)
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Категория',
                border: OutlineInputBorder(),
              ),
              items: _categories.map((cat) {
                return DropdownMenuItem(value: cat, child: Text(cat));
              }).toList(),
              onChanged: (value) => setState(() => _selectedCategory = value!),
            ),
            const SizedBox(height: 16),
            // Количество + Ед.изм. (Row)
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Количество',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedUnit,
                    decoration: const InputDecoration(
                      labelText: 'Ед.изм.',
                      border: OutlineInputBorder(),
                    ),
                    items: _units.map((unit) {
                      return DropdownMenuItem(value: unit, child: Text(unit));
                    }).toList(),
                    onChanged: (value) => setState(() => _selectedUnit = value!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Срок годности
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  locale: const Locale('ru', 'RU'),
                  initialDate: _expiryDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 3650)),
                );
                if (date != null) setState(() => _expiryDate = date);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Срок годности',
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  _expiryDate == null
                      ? 'Не выбран'
                      : formatRuDate(_expiryDate!),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Описание
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Описание',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (_editingResource != null) ...[
              TextField(
                controller: _actionAmountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Количество действия',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _handleReplenish,
                      child: const Text('Пополнить'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _handleSubtract,
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Отметить расход'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            // Критический уровень
            TextField(
              controller: _criticalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Критический уровень',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _openReceiptCamera,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Сделать фото чека'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: Color(0xFF6366F1)),
                foregroundColor: const Color(0xFF6366F1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            if (widget.resourceId != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _confirmDeleteResource,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Удалить ресурс'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _handleAdd,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Сохранить',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Отмена',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}