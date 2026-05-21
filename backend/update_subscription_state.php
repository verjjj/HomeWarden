<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'update_subscription_state.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$clientId = trim((string)($input['client_id'] ?? ''));
$isPaused = !empty($input['is_paused']) ? 1 : 0;
$nextBilling = trim((string)($input['next_billing'] ?? ''));
$lastChargedAt = $input['last_charged_at'] ?? null;

if ($email === '' || $clientId === '' || $nextBilling === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);
    $lastCharged = ($lastChargedAt === null || trim((string)$lastChargedAt) === '') ? null : $lastChargedAt;

    $params = [
        'is_paused' => $isPaused,
        'next_billing' => $nextBilling,
        'last_charged_at' => $lastCharged,
        'user_id' => $userId,
    ];

    if (tableHasColumn($pdo, 'subscriptions', 'client_id')) {
        $stmt = $pdo->prepare(
            'UPDATE subscriptions
             SET is_paused = :is_paused,
                 next_billing = :next_billing,
                 last_charged_at = :last_charged_at
             WHERE user_id = :user_id AND client_id = :client_id'
        );
        $params['client_id'] = $clientId;
        $stmt->execute($params);
    } elseif (preg_match('/^subscription-(\d+)$/', $clientId, $m)) {
        $stmt = $pdo->prepare(
            'UPDATE subscriptions
             SET is_paused = :is_paused,
                 next_billing = :next_billing,
                 last_charged_at = :last_charged_at
             WHERE user_id = :user_id AND id = :id'
        );
        $params['id'] = (int)$m[1];
        $stmt->execute($params);
    } else {
        fail('Не удалось определить подписку для обновления');
    }

    ok(['message' => 'Состояние подписки обновлено']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
