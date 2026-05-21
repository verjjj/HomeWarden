<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'delete_finance_operation.php доступен. Используйте POST JSON.']);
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

    if (tableHasColumn($pdo, 'finance_operations', 'client_id')) {
        $stmt = $pdo->prepare(
            'DELETE FROM finance_operations WHERE user_id = :user_id AND client_id = :client_id'
        );
        $stmt->execute(['user_id' => $userId, 'client_id' => $clientId]);
    } elseif (preg_match('/^operation-(\d+)$/', $clientId, $m)) {
        $stmt = $pdo->prepare(
            'DELETE FROM finance_operations WHERE user_id = :user_id AND id = :id'
        );
        $stmt->execute(['user_id' => $userId, 'id' => (int)$m[1]]);
    } else {
        fail('Не удалось определить операцию для удаления');
    }

    ok(['message' => 'Операция удалена']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
