<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'save_budget_plan.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$category = trim((string)($input['category'] ?? ''));
$plannedAmount = (float)($input['planned_amount'] ?? 0);
$periodMonth = trim((string)($input['period_month'] ?? ''));

if ($email === '' || $category === '' || $periodMonth === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);

    $stmt = $pdo->prepare(
        'INSERT INTO budget_plans (user_id, category, planned_amount, period_month)
         VALUES (:user_id, :category, :planned_amount, :period_month)
         ON DUPLICATE KEY UPDATE
           planned_amount = VALUES(planned_amount)'
    );
    $stmt->execute([
        'user_id' => $userId,
        'category' => $category,
        'planned_amount' => $plannedAmount,
        'period_month' => $periodMonth,
    ]);

    ok(['message' => 'План бюджета сохранен']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
