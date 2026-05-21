<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'load_user_data.php доступен. Используйте POST JSON с email.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));

if ($email === '') {
    fail('Email обязателен');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);

    $hasResourceClientId = tableHasColumn($pdo, 'resources', 'client_id');
    $hasSubClientId = tableHasColumn($pdo, 'subscriptions', 'client_id');
    $hasOpClientId = tableHasColumn($pdo, 'finance_operations', 'client_id');
    $hasNoteClientId = tableHasColumn($pdo, 'calendar_notes', 'client_id');

    $resourceCols = $hasResourceClientId
        ? 'id, client_id, name, category, unit, quantity, critical_level, expiry_date, created_at'
        : 'id, name, category, unit, quantity, critical_level, expiry_date, created_at';
    $resources = $pdo->prepare(
        "SELECT $resourceCols FROM resources WHERE user_id = :user_id ORDER BY created_at DESC"
    );
    $resources->execute(['user_id' => $userId]);
    $resourcesRows = attachClientIds($resources->fetchAll(), 'resource');

    $subCols = $hasSubClientId
        ? 'id, client_id, name, category, price, period_months, next_billing, is_paused, last_charged_at, created_at'
        : 'id, name, category, price, period_months, next_billing, is_paused, last_charged_at, created_at';
    $subscriptions = $pdo->prepare(
        "SELECT $subCols FROM subscriptions WHERE user_id = :user_id ORDER BY created_at DESC"
    );
    $subscriptions->execute(['user_id' => $userId]);
    $subscriptionsRows = attachClientIds($subscriptions->fetchAll(), 'subscription');

    $opCols = $hasOpClientId
        ? 'id, client_id, is_income, amount, category, operation_date, description, created_at'
        : 'id, is_income, amount, category, operation_date, description, created_at';
    $operations = $pdo->prepare(
        "SELECT $opCols FROM finance_operations WHERE user_id = :user_id ORDER BY operation_date DESC, created_at DESC"
    );
    $operations->execute(['user_id' => $userId]);
    $operationsRows = attachClientIds($operations->fetchAll(), 'operation');

    $noteCols = $hasNoteClientId
        ? 'id, client_id, note_date, note_text, created_at'
        : 'id, note_date, note_text, created_at';
    $notes = $pdo->prepare(
        "SELECT $noteCols FROM calendar_notes WHERE user_id = :user_id ORDER BY note_date DESC, created_at DESC"
    );
    $notes->execute(['user_id' => $userId]);
    $notesRows = attachClientIds($notes->fetchAll(), 'note');

    $now = new DateTime('now');
    $periodMonth = $now->format('Y-m');
    $budget = $pdo->prepare(
        'SELECT category, planned_amount
         FROM budget_plans
         WHERE user_id = :user_id AND period_month = :period_month
         ORDER BY category'
    );
    $budget->execute([
        'user_id' => $userId,
        'period_month' => $periodMonth,
    ]);

    $categories = $pdo->prepare(
        'SELECT title, is_income
         FROM finance_categories
         WHERE user_id = :user_id
         ORDER BY is_income DESC, title ASC'
    );
    $categories->execute(['user_id' => $userId]);

    ok([
        'data' => [
            'resources' => $resourcesRows,
            'subscriptions' => $subscriptionsRows,
            'operations' => $operationsRows,
            'notes' => $notesRows,
            'budget_plan' => $budget->fetchAll(),
            'categories' => $categories->fetchAll(),
        ],
    ]);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
