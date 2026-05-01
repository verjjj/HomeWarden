import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_state.dart';

class AppBackendService {
  AppBackendService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String _baseUrl = 'http://localhost:8080/homewarden_api';

  Future<void> saveResource({
    required String email,
    required ResourceItem resource,
  }) async {
    await _post(
      'save_resource.php',
      {
        'email': email,
        'client_id': resource.id,
        'name': resource.name,
        'category': resource.category,
        'unit': resource.unit,
        'quantity': resource.quantity,
        'critical_level': resource.criticalLevel,
        'expiry_date': resource.expiryDate?.toIso8601String().split('T').first,
      },
    );
  }

  Future<void> saveSubscription({
    required String email,
    required SubscriptionItem subscription,
  }) async {
    await _post(
      'save_subscription.php',
      {
        'email': email,
        'client_id': subscription.id,
        'name': subscription.name,
        'category': subscription.category,
        'price': subscription.price,
        'period_months': subscription.periodMonths,
        'next_billing': subscription.nextBilling.toIso8601String().split('T').first,
        'is_paused': subscription.isPaused,
        'last_charged_at': subscription.lastChargedAt?.toIso8601String().split('T').first,
      },
    );
  }

  Future<void> saveFinanceOperation({
    required String email,
    required FinanceOperation operation,
  }) async {
    await _post(
      'save_finance_operation.php',
      {
        'email': email,
        'client_id': operation.id,
        'is_income': operation.isIncome,
        'amount': operation.amount,
        'category': operation.category,
        'operation_date': operation.date.toIso8601String().split('T').first,
        'description': operation.description,
      },
    );
  }

  Future<void> saveNote({
    required String email,
    required CalendarNote note,
  }) async {
    await _post(
      'save_note.php',
      {
        'email': email,
        'client_id': note.id,
        'note_date': note.date.toIso8601String().split('T').first,
        'note_text': note.text,
      },
    );
  }

  Future<void> saveBudgetPlan({
    required String email,
    required String category,
    required double plannedAmount,
    required String periodMonth,
  }) async {
    await _post(
      'save_budget_plan.php',
      {
        'email': email,
        'category': category,
        'planned_amount': plannedAmount,
        'period_month': periodMonth,
      },
    );
  }

  Future<void> saveFinanceCategory({
    required String email,
    required String title,
    required bool isIncome,
  }) async {
    await _post(
      'save_finance_category.php',
      {
        'email': email,
        'title': title,
        'is_income': isIncome,
      },
    );
  }

  Future<void> updateSubscriptionState({
    required String email,
    required SubscriptionItem subscription,
  }) async {
    await _post(
      'update_subscription_state.php',
      {
        'email': email,
        'client_id': subscription.id,
        'is_paused': subscription.isPaused,
        'next_billing': subscription.nextBilling.toIso8601String().split('T').first,
        'last_charged_at': subscription.lastChargedAt?.toIso8601String().split('T').first,
      },
    );
  }

  Future<void> deleteSubscription({
    required String email,
    required String clientId,
  }) async {
    await _post(
      'delete_subscription.php',
      {
        'email': email,
        'client_id': clientId,
      },
    );
  }

  Future<UserSnapshot> loadUserData(String email) async {
    final uri = Uri.parse('$_baseUrl/load_user_data.php');
    final response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email}),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      throw StateError('Invalid backend response: ${response.body}');
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      return const UserSnapshot.empty();
    }
    return UserSnapshot.fromJson(data);
  }

  Future<void> _post(String endpoint, Map<String, dynamic> payload) async {
    final uri = Uri.parse('$_baseUrl/$endpoint');
    final response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      throw StateError('Invalid backend response: ${response.body}');
    }
  }
}

class UserSnapshot {
  final List<ResourceItem> resources;
  final List<SubscriptionItem> subscriptions;
  final List<FinanceOperation> operations;
  final List<CalendarNote> notes;
  final Map<String, double> budgetPlan;
  final List<String> incomeCategories;
  final List<String> expenseCategories;

  const UserSnapshot({
    required this.resources,
    required this.subscriptions,
    required this.operations,
    required this.notes,
    required this.budgetPlan,
    required this.incomeCategories,
    required this.expenseCategories,
  });

  const UserSnapshot.empty()
      : resources = const [],
        subscriptions = const [],
        operations = const [],
        notes = const [],
        budgetPlan = const {},
        incomeCategories = const [],
        expenseCategories = const [];

  factory UserSnapshot.fromJson(Map<String, dynamic> json) {
    double _toDouble(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0;
      return 0;
    }

    int _toInt(dynamic value) {
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    bool _toBool(dynamic value) {
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) return value == '1' || value.toLowerCase() == 'true';
      return false;
    }

    DateTime _parseDateTime(dynamic value, DateTime fallback) {
      if (value is String && value.trim().isNotEmpty) {
        return DateTime.tryParse(value) ?? fallback;
      }
      return fallback;
    }

    DateTime? _parseNullableDate(dynamic value) {
      if (value is String && value.trim().isNotEmpty) {
        return DateTime.tryParse(value);
      }
      return null;
    }

    final resourcesRaw = (json['resources'] as List?) ?? const [];
    final subscriptionsRaw = (json['subscriptions'] as List?) ?? const [];
    final operationsRaw = (json['operations'] as List?) ?? const [];
    final notesRaw = (json['notes'] as List?) ?? const [];
    final budgetsRaw = (json['budget_plan'] as List?) ?? const [];
    final categoriesRaw = (json['categories'] as List?) ?? const [];

    final resources = resourcesRaw
        .whereType<Map>()
        .map((raw) => raw.cast<String, dynamic>())
        .map(
          (row) => ResourceItem(
            id: row['client_id']?.toString() ?? 'resource-${row['id']}',
            name: row['name']?.toString() ?? '',
            category: row['category']?.toString() ?? 'Продукты',
            unit: row['unit']?.toString() ?? 'шт',
            quantity: _toDouble(row['quantity']),
            criticalLevel: _toDouble(row['critical_level']),
            expiryDate: _parseNullableDate(row['expiry_date']),
            createdAt: _parseDateTime(row['created_at'], DateTime.now()),
          ),
        )
        .toList();

    final subscriptions = subscriptionsRaw
        .whereType<Map>()
        .map((raw) => raw.cast<String, dynamic>())
        .map(
          (row) => SubscriptionItem(
            id: row['client_id']?.toString() ?? 'subscription-${row['id']}',
            name: row['name']?.toString() ?? '',
            category: row['category']?.toString() ?? 'Подписки',
            price: _toDouble(row['price']),
            periodMonths: _toInt(row['period_months']),
            nextBilling: _parseDateTime(row['next_billing'], DateTime.now()),
            isPaused: _toBool(row['is_paused']),
            lastChargedAt: _parseNullableDate(row['last_charged_at']),
          ),
        )
        .toList();

    final operations = operationsRaw
        .whereType<Map>()
        .map((raw) => raw.cast<String, dynamic>())
        .map(
          (row) => FinanceOperation(
            id: row['client_id']?.toString() ?? 'operation-${row['id']}',
            isIncome: _toBool(row['is_income']),
            amount: _toDouble(row['amount']),
            category: row['category']?.toString() ?? 'Прочее',
            date: _parseDateTime(row['operation_date'], DateTime.now()),
            description: row['description']?.toString() ?? '',
          ),
        )
        .toList();

    final notes = notesRaw
        .whereType<Map>()
        .map((raw) => raw.cast<String, dynamic>())
        .map(
          (row) => CalendarNote(
            id: row['client_id']?.toString() ?? 'note-${row['id']}',
            date: _parseDateTime(row['note_date'], DateTime.now()),
            text: row['note_text']?.toString() ?? '',
          ),
        )
        .toList();

    final budget = <String, double>{};
    for (final raw in budgetsRaw.whereType<Map>()) {
      final row = raw.cast<String, dynamic>();
      final category = row['category']?.toString() ?? '';
      if (category.isEmpty) continue;
      budget[category] = _toDouble(row['planned_amount']);
    }

    final incomeCategories = <String>[];
    final expenseCategories = <String>[];
    for (final raw in categoriesRaw.whereType<Map>()) {
      final row = raw.cast<String, dynamic>();
      final title = row['title']?.toString() ?? '';
      if (title.isEmpty) continue;
      final isIncome = _toBool(row['is_income']);
      if (isIncome) {
        incomeCategories.add(title);
      } else {
        expenseCategories.add(title);
      }
    }

    return UserSnapshot(
      resources: resources,
      subscriptions: subscriptions,
      operations: operations,
      notes: notes,
      budgetPlan: budget,
      incomeCategories: incomeCategories,
      expenseCategories: expenseCategories,
    );
  }
}
