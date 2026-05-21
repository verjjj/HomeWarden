<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'save_finance_operation.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$clientId = trim((string)($input['client_id'] ?? ''));
$isIncome = !empty($input['is_income']) ? 1 : 0;
$amount = (float)($input['amount'] ?? 0);
$category = trim((string)($input['category'] ?? ''));
$operationDate = trim((string)($input['operation_date'] ?? ''));
$description = trim((string)($input['description'] ?? ''));

if ($email === '' || $category === '' || $operationDate === '' || $description === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);

    if (tableHasColumn($pdo, 'finance_operations', 'client_id') && $clientId !== '') {
        $stmt = $pdo->prepare(
            'INSERT INTO finance_operations (user_id, client_id, is_income, amount, category, operation_date, description)
             VALUES (:user_id, :client_id, :is_income, :amount, :category, :operation_date, :description)
             ON DUPLICATE KEY UPDATE
               is_income = VALUES(is_income),
               amount = VALUES(amount),
               category = VALUES(category),
               operation_date = VALUES(operation_date),
               description = VALUES(description)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'client_id' => $clientId,
            'is_income' => $isIncome,
            'amount' => $amount,
            'category' => $category,
            'operation_date' => $operationDate,
            'description' => $description,
        ]);
    } else {
        $stmt = $pdo->prepare(
            'INSERT INTO finance_operations (user_id, is_income, amount, category, operation_date, description)
             VALUES (:user_id, :is_income, :amount, :category, :operation_date, :description)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'is_income' => $isIncome,
            'amount' => $amount,
            'category' => $category,
            'operation_date' => $operationDate,
            'description' => $description,
        ]);
    }

    ok(['message' => 'Операция сохранена']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
