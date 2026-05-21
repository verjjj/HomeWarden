<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'delete_subscription.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$clientId = trim((string)($input['client_id'] ?? ''));

if ($email === '' || $clientId === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);

    if (tableHasColumn($pdo, 'subscriptions', 'client_id')) {
        $stmt = $pdo->prepare(
            'DELETE FROM subscriptions WHERE user_id = :user_id AND client_id = :client_id'
        );
        $stmt->execute(['user_id' => $userId, 'client_id' => $clientId]);
    } elseif (preg_match('/^subscription-(\d+)$/', $clientId, $m)) {
        $stmt = $pdo->prepare(
            'DELETE FROM subscriptions WHERE user_id = :user_id AND id = :id'
        );
        $stmt->execute(['user_id' => $userId, 'id' => (int)$m[1]]);
    } else {
        fail('Не удалось определить подписку для удаления');
    }

    ok(['message' => 'Подписка удалена']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
