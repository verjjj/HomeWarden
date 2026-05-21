<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'save_subscription.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$clientId = trim((string)($input['client_id'] ?? ''));
$name = trim((string)($input['name'] ?? ''));
$category = trim((string)($input['category'] ?? ''));
$price = (float)($input['price'] ?? 0);
$periodMonths = (int)($input['period_months'] ?? 1);
$nextBilling = trim((string)($input['next_billing'] ?? ''));
$isPaused = !empty($input['is_paused']) ? 1 : 0;
$lastChargedAt = $input['last_charged_at'] ?? null;

if ($email === '' || $name === '' || $category === '' || $nextBilling === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);
    $lastCharged = ($lastChargedAt === null || trim((string)$lastChargedAt) === '') ? null : $lastChargedAt;

    if (tableHasColumn($pdo, 'subscriptions', 'client_id') && $clientId !== '') {
        $stmt = $pdo->prepare(
            'INSERT INTO subscriptions (user_id, client_id, name, category, price, period_months, next_billing, is_paused, last_charged_at)
             VALUES (:user_id, :client_id, :name, :category, :price, :period_months, :next_billing, :is_paused, :last_charged_at)
             ON DUPLICATE KEY UPDATE
               name = VALUES(name),
               category = VALUES(category),
               price = VALUES(price),
               period_months = VALUES(period_months),
               next_billing = VALUES(next_billing),
               is_paused = VALUES(is_paused),
               last_charged_at = VALUES(last_charged_at)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'client_id' => $clientId,
            'name' => $name,
            'category' => $category,
            'price' => $price,
            'period_months' => $periodMonths,
            'next_billing' => $nextBilling,
            'is_paused' => $isPaused,
            'last_charged_at' => $lastCharged,
        ]);
    } else {
        $stmt = $pdo->prepare(
            'INSERT INTO subscriptions (user_id, name, category, price, period_months, next_billing, is_paused, last_charged_at)
             VALUES (:user_id, :name, :category, :price, :period_months, :next_billing, :is_paused, :last_charged_at)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'name' => $name,
            'category' => $category,
            'price' => $price,
            'period_months' => $periodMonths,
            'next_billing' => $nextBilling,
            'is_paused' => $isPaused,
            'last_charged_at' => $lastCharged,
        ]);
    }

    ok(['message' => 'Подписка сохранена']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
