<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'save_finance_category.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$title = trim((string)($input['title'] ?? ''));
$isIncome = !empty($input['is_income']) ? 1 : 0;

if ($email === '' || $title === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);

    $stmt = $pdo->prepare(
        'INSERT INTO finance_categories (user_id, title, is_income)
         VALUES (:user_id, :title, :is_income)
         ON DUPLICATE KEY UPDATE title = VALUES(title)'
    );
    $stmt->execute([
        'user_id' => $userId,
        'title' => $title,
        'is_income' => $isIncome,
    ]);

    ok(['message' => 'Категория сохранена']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
