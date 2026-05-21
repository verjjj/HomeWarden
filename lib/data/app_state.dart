import 'package:flutter/material.dart';
import 'app_backend_service.dart';
import '../utils/date_formatters.dart';

enum ResourceOperationType { replenish, consume }

class ResourceOperation {
  ResourceOperation({
    required this.timestamp,
    required this.type,
    required this.amount,
  });

  final DateTime timestamp;
  final ResourceOperationType type;
  final double amount;
}

class ResourceItem {
  ResourceItem({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.quantity,
    required this.criticalLevel,
    this.expiryDate,
    DateTime? createdAt,
    List<ResourceOperation>? history,
  })  : createdAt = createdAt ?? DateTime.now(),
        history = history ?? [];

  final String id;
  String name;
  String category;
  String unit;
  double quantity;
  double criticalLevel;
  DateTime? expiryDate;
  final DateTime createdAt;
  final List<ResourceOperation> history;
}

class SubscriptionItem {
  SubscriptionItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.periodMonths,
    required this.nextBilling,
    this.isPaused = false,
    this.lastChargedAt,
  });

  final String id;
  String name;
  String category;
  double price;
  int periodMonths;
  DateTime nextBilling;
  bool isPaused;
  DateTime? lastChargedAt;
}

class FinanceOperation {
  FinanceOperation({
    required this.id,
    required this.isIncome,
    required this.amount,
    required this.category,
    required this.date,
    required this.description,
  });

  final String id;
  final bool isIncome;
  final double amount;
  final String category;
  final DateTime date;
  final String description;
}

class CalendarNote {
  CalendarNote({
    required this.id,
    required this.date,
    required this.text,
  });

  final String id;
  final DateTime date;
  final String text;
}

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();
  final AppBackendService _backendService = AppBackendService();

  final List<ResourceItem> resources = [];
  final List<SubscriptionItem> subscriptions = [];
  final List<FinanceOperation> operations = [];

  final List<CalendarNote> notes = [];
  final List<String> incomeCategories = ['Зарплата', 'Премия', 'Подарок', 'Фриланс'];
  final List<String> expenseCategories = ['Продукты', 'Подписки', 'Транспорт', 'Развлечения', 'Здоровье'];
  final Map<String, double> budgetPlan = {
    'Продукты': 15000,
    'Подписки': 1500,
    'Транспорт': 3000,
    'Развлечения': 5000,
    'Здоровье': 2000,
  };

  String userName = 'Пользователь';
  String userEmail = 'user@example.com';

  String _id(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}';

  ResourceItem? findResourceById(String id) {
    for (final resource in resources) {
      if (resource.id == id) return resource;
    }
    return null;
  }

  void upsertResource({
    String? id,
    required String name,
    required String category,
    required String unit,
    required double quantity,
    required double criticalLevel,
    DateTime? expiryDate,
    bool addHistory = true,
  }) {
    final item = id == null ? null : findResourceById(id);
    if (item == null) {
      final newResource = ResourceItem(
        id: _id('resource'),
        name: name,
        category: category,
        unit: unit,
        quantity: quantity,
        criticalLevel: criticalLevel,
        expiryDate: expiryDate,
        history: addHistory
            ? [
                ResourceOperation(
                  timestamp: DateTime.now(),
                  type: ResourceOperationType.replenish,
                  amount: quantity,
                ),
              ]
            : [],
      );
      resources.insert(
        0,
        newResource,
      );
      _persistResource(newResource);
    } else {
      item.name = name;
      item.category = category;
      item.unit = unit;
      item.quantity = quantity;
      item.criticalLevel = criticalLevel;
      item.expiryDate = expiryDate;
      _persistResource(item);
    }
    notifyListeners();
  }

  void removeResource(String id) {
    resources.removeWhere((item) => item.id == id);
    _persist(() => _backendService.deleteResource(email: userEmail, clientId: id));
    notifyListeners();
  }

  void applyResourceOperation({
    required String resourceId,
    required ResourceOperationType type,
    required double amount,
  }) {
    final item = findResourceById(resourceId);
    if (item == null || amount <= 0) return;

    if (type == ResourceOperationType.consume) {
      item.quantity = (item.quantity - amount).clamp(0, double.infinity);
    } else {
      item.quantity += amount;
    }

    item.history.insert(
      0,
      ResourceOperation(
        timestamp: DateTime.now(),
        type: type,
        amount: amount,
      ),
    );
    notifyListeners();
  }

  DateTime? forecastResourceEndDate(ResourceItem item) {
    final cutoff = DateTime.now().subtract(const Duration(days: 180));
    final consumption = item.history.where((entry) {
      return entry.type == ResourceOperationType.consume &&
          entry.timestamp.isAfter(cutoff);
    }).toList();
    if (consumption.isEmpty) return null;

    double total = 0;
    for (final operation in consumption) {
      total += operation.amount;
    }
    final days = DateTime.now().difference(cutoff).inDays;
    if (days <= 0) return null;
    final avgDaily = total / days;
    if (avgDaily <= 0) return null;

    final daysLeft = (item.quantity / avgDaily).ceil();
    final forecast = DateTime.now().add(Duration(days: daysLeft));
    if (item.expiryDate != null && item.expiryDate!.isBefore(forecast)) {
      return item.expiryDate;
    }
    return forecast;
  }

  List<String> resourceNotifications() {
    final items = <String>[];
    for (final resource in resources) {
      if (resource.quantity <= resource.criticalLevel) {
        items.add('${resource.name}: достигнут критический остаток');
      }
      if (resource.expiryDate != null) {
        final daysToExpiry = resource.expiryDate!.difference(DateTime.now()).inDays;
        if (daysToExpiry >= 0 && daysToExpiry <= 7) {
          items.add(
            '${resource.name}: срок годности истекает через $daysToExpiry дн.',
          );
        }
      }
      final forecast = forecastResourceEndDate(resource);
      if (forecast != null) {
        final daysLeft = forecast.difference(DateTime.now()).inDays;
        if (daysLeft >= 0 && daysLeft <= 7) {
          items.add(
            '${resource.name}: закончится через $daysLeft дн. (${formatRuDate(forecast)})',
          );
        }
      }
    }
    return items;
  }

  void addSubscription(SubscriptionItem item) {
    subscriptions.insert(0, item);
    if (!expenseCategories.contains('Подписки')) {
      expenseCategories.add('Подписки');
    }
    _persistSubscription(item);
    notifyListeners();
  }

  void removeSubscription(String id) {
    subscriptions.removeWhere((item) => item.id == id);
    _persist(() => _backendService.deleteSubscription(email: userEmail, clientId: id));
    notifyListeners();
  }

  void toggleSubscriptionPause(String id) {
    final item = subscriptions.firstWhere((sub) => sub.id == id);
    item.isPaused = !item.isPaused;
    _persistSubscriptionState(item);
    notifyListeners();
  }

  void processDueSubscriptionCharges() {
    var hasUpdates = false;
    final now = DateTime.now();
    for (final sub in subscriptions) {
      if (sub.isPaused) continue;
      var next = sub.nextBilling;
      while (!next.isAfter(now)) {
        final chargeDay = DateUtils.dateOnly(next);
        if (sub.lastChargedAt == null || !DateUtils.isSameDay(sub.lastChargedAt, chargeDay)) {
          addOperation(
            FinanceOperation(
              id: _id('sub-op'),
              isIncome: false,
              amount: sub.price,
              category: 'Подписки',
              date: next,
              description: 'Автосписание: ${sub.name}',
            ),
          );
          sub.lastChargedAt = chargeDay;
          hasUpdates = true;
        }
        next = DateTime(next.year, next.month + sub.periodMonths, next.day);
      }
      if (next != sub.nextBilling) {
        sub.nextBilling = next;
        _persistSubscriptionState(sub);
        hasUpdates = true;
      }
    }
    if (hasUpdates) {
      notifyListeners();
    }
  }

  List<String> subscriptionNotifications() {
    final items = <String>[];
    for (final sub in subscriptions) {
      if (sub.isPaused) continue;
      final days = sub.nextBilling.difference(DateTime.now()).inDays;
      if (days >= 1 && days <= 3) {
        items.add(
          'Через $days дн. списание ${sub.price.toStringAsFixed(0)} ₽: ${sub.name}',
        );
      }
    }
    return items;
  }

  void addOperation(FinanceOperation operation) {
    operations.insert(0, operation);
    _persistFinanceOperation(operation);
    notifyListeners();
  }

  void removeOperation(String id) {
    operations.removeWhere((item) => item.id == id);
    _persist(() => _backendService.deleteFinanceOperation(email: userEmail, clientId: id));
    notifyListeners();
  }

  double totalIncome() => operations.where((o) => o.isIncome).fold(0, (s, o) => s + o.amount);
  double totalExpense() => operations.where((o) => !o.isIncome).fold(0, (s, o) => s + o.amount);
  double balance() => totalIncome() - totalExpense();

  void updateBudgetPlan(String category, double value) {
    budgetPlan[category] = value;
    _persistBudgetPlan(category, value);
    notifyListeners();
  }

  double spentByCategory(String category) {
    return operations
        .where((o) => !o.isIncome && o.category == category)
        .fold(0, (s, o) => s + o.amount);
  }

  void addNote(DateTime date, String text) {
    final note = CalendarNote(id: _id('note'), date: DateUtils.dateOnly(date), text: text);
    notes.insert(
      0,
      note,
    );
    _persistNote(note);
    notifyListeners();
  }

  List<CalendarNote> notesForDay(DateTime day) {
    final d = DateUtils.dateOnly(day);
    return notes.where((note) => DateUtils.isSameDay(note.date, d)).toList();
  }

  List<String> calendarEventLinesForDay(DateTime day) {
    final d = DateUtils.dateOnly(day);
    final lines = <String>[];

    for (final resource in resources) {
      if (resource.expiryDate != null && DateUtils.isSameDay(resource.expiryDate, d)) {
        lines.add('Срок годности: ${resource.name}');
      }
      final forecast = forecastResourceEndDate(resource);
      if (forecast != null && DateUtils.isSameDay(forecast, d)) {
        lines.add('Прогноз окончания: ${resource.name}');
      }
    }

    for (final sub in subscriptions) {
      if (DateUtils.isSameDay(sub.nextBilling, d)) {
        lines.add('Списание подписки: ${sub.name}');
      }
    }

    return lines;
  }

  bool hasEventsOnDay(DateTime day) {
    final d = DateUtils.dateOnly(day);
    if (notes.any((note) => DateUtils.isSameDay(note.date, d))) return true;
    if (subscriptions.any((sub) => DateUtils.isSameDay(sub.nextBilling, d))) return true;
    for (final resource in resources) {
      final forecast = forecastResourceEndDate(resource);
      if (forecast != null && DateUtils.isSameDay(forecast, d)) return true;
      if (resource.expiryDate != null && DateUtils.isSameDay(resource.expiryDate, d)) return true;
    }
    return false;
  }

  List<String> aiAssistantTips() {
    final tips = <String>[];
    final lowResources = resources.where((r) => r.quantity <= r.criticalLevel).toList();
    if (lowResources.isNotEmpty) {
      tips.add('Пополнить: ${lowResources.map((r) => r.name).join(', ')}.');
    }
    final dueSubs = subscriptions.where((s) {
      final days = s.nextBilling.difference(DateTime.now()).inDays;
      return !s.isPaused && days >= 0 && days <= 3;
    }).toList();
    if (dueSubs.isNotEmpty) {
      tips.add('Проверить подписки перед списанием: ${dueSubs.map((s) => s.name).join(', ')}.');
    }
    final overBudget = budgetPlan.entries.where((entry) => spentByCategory(entry.key) > entry.value);
    if (overBudget.isNotEmpty) {
      tips.add('Есть превышение бюджета по категориям: ${overBudget.map((e) => e.key).join(', ')}.');
    }
    if (tips.isEmpty) {
      tips.add('Все под контролем. Можно добавить заметки в календарь и обновить план на месяц.');
    }
    return tips;
  }

  void importReceiptText(String text) {
    final lines = text.split('\n');
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final amount = double.tryParse(parts.last.replaceAll(',', '.'));
      if (amount == null) continue;
      final name = parts.sublist(0, parts.length - 1).join(' ');
      upsertResource(
        name: name,
        category: 'Продукты',
        unit: 'шт',
        quantity: amount,
        criticalLevel: 1,
      );
    }
  }

  void addFinanceCategory({required bool isIncome, required String category}) {
    final value = category.trim();
    if (value.isEmpty) return;
    if (isIncome) {
      if (!incomeCategories.contains(value)) incomeCategories.add(value);
    } else {
      if (!expenseCategories.contains(value)) expenseCategories.add(value);
      budgetPlan.putIfAbsent(value, () => 0);
      _persistBudgetPlan(value, budgetPlan[value] ?? 0);
    }
    _persist(
      () => _backendService.saveFinanceCategory(
        email: userEmail,
        title: value,
        isIncome: isIncome,
      ),
    );
    notifyListeners();
  }

  void updateUserProfile({required String email, String? name}) {
    userEmail = email.trim();
    if (name != null && name.trim().isNotEmpty) {
      userName = name.trim();
    } else if (email.contains('@')) {
      userName = email.split('@').first;
    }
    notifyListeners();
  }

  Future<String> loadUserData() async {
    if (userEmail.trim().isEmpty || userEmail == 'user@example.com') {
      return 'Пользователь не авторизован';
    }
    final snapshot = await _backendService.loadUserData(userEmail);

    resources
      ..clear()
      ..addAll(snapshot.resources);
    subscriptions
      ..clear()
      ..addAll(snapshot.subscriptions);
    operations
      ..clear()
      ..addAll(snapshot.operations);
    notes
      ..clear()
      ..addAll(snapshot.notes);

    if (snapshot.incomeCategories.isNotEmpty) {
      incomeCategories
        ..clear()
        ..addAll(snapshot.incomeCategories.toSet());
    }

    if (snapshot.expenseCategories.isNotEmpty) {
      expenseCategories
        ..clear()
        ..addAll(snapshot.expenseCategories.toSet());
    }

    if (snapshot.budgetPlan.isNotEmpty) {
      budgetPlan
        ..clear()
        ..addAll(snapshot.budgetPlan);
    }

    // Keep UI consistent even if backend has no category rows yet.
    for (final category in budgetPlan.keys) {
      if (!expenseCategories.contains(category)) {
        expenseCategories.add(category);
      }
    }

    notifyListeners();

    return 'Загружено: ресурсов ${resources.length}, подписок ${subscriptions.length}, '
        'операций ${operations.length}, заметок ${notes.length}';
  }

  void _persistResource(ResourceItem resource) {
    _persist(() => _backendService.saveResource(email: userEmail, resource: resource));
  }

  void _persistSubscription(SubscriptionItem subscription) {
    _persist(
      () => _backendService.saveSubscription(email: userEmail, subscription: subscription),
    );
  }

  void _persistFinanceOperation(FinanceOperation operation) {
    _persist(
      () => _backendService.saveFinanceOperation(email: userEmail, operation: operation),
    );
  }

  void _persistNote(CalendarNote note) {
    _persist(
      () => _backendService.saveNote(email: userEmail, note: note),
    );
  }

  void _persistBudgetPlan(String category, double value) {
    final now = DateTime.now();
    final periodMonth =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    _persist(
      () => _backendService.saveBudgetPlan(
        email: userEmail,
        category: category,
        plannedAmount: value,
        periodMonth: periodMonth,
      ),
    );
  }

  void _persistSubscriptionState(SubscriptionItem subscription) {
    _persist(
      () => _backendService.updateSubscriptionState(
        email: userEmail,
        subscription: subscription,
      ),
    );
  }

  void _persist(Future<void> Function() call) {
    if (userEmail.trim().isEmpty || userEmail == 'user@example.com') {
      return;
    }
    call().catchError((error) {
      debugPrint('Ошибка сохранения в БД: $error');
    });
  }
}
