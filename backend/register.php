<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok([
        'message' => 'register.php доступен. Используйте POST с полями email и password.',
        'expected_method' => 'POST',
    ]);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$password = (string)($input['password'] ?? '');

if ($email === '' || $password === '') {
    fail('Email и пароль обязательны');
}

if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    fail('Неверный формат email');
}

if (mb_strlen($password) < 6) {
    fail('Пароль должен быть минимум 6 символов');
}

try {
    $pdo = getDbConnection();

    $check = $pdo->prepare('SELECT id FROM users WHERE email = :email LIMIT 1');
    $check->execute(['email' => $email]);
    if ($check->fetch()) {
        fail('Пользователь с таким email уже существует', 409);
    }

    $stmt = $pdo->prepare(
        'INSERT INTO users (email, password_hash, created_at) VALUES (:email, :password_hash, NOW())'
    );
    $stmt->execute([
        'email' => $email,
        'password_hash' => password_hash($password, PASSWORD_DEFAULT),
    ]);

    $userId = (int)$pdo->lastInsertId();
    $periodMonth = (new DateTime('now'))->format('Y-m');

    $incomeDefaults = ['Зарплата', 'Премия', 'Подарок', 'Фриланс'];
    $expenseDefaults = ['Продукты', 'Подписки', 'Транспорт', 'Развлечения', 'Здоровье'];
    $budgetDefaults = [
        'Продукты' => 15000,
        'Подписки' => 1500,
        'Транспорт' => 3000,
        'Развлечения' => 5000,
        'Здоровье' => 2000,
    ];

    $catStmt = $pdo->prepare(
        'INSERT INTO finance_categories (user_id, title, is_income)
         VALUES (:user_id, :title, :is_income)
         ON DUPLICATE KEY UPDATE title = VALUES(title)'
    );
    foreach ($incomeDefaults as $title) {
        $catStmt->execute(['user_id' => $userId, 'title' => $title, 'is_income' => 1]);
    }
    foreach ($expenseDefaults as $title) {
        $catStmt->execute(['user_id' => $userId, 'title' => $title, 'is_income' => 0]);
    }

    $budgetStmt = $pdo->prepare(
        'INSERT INTO budget_plans (user_id, category, planned_amount, period_month)
         VALUES (:user_id, :category, :planned_amount, :period_month)
         ON DUPLICATE KEY UPDATE planned_amount = VALUES(planned_amount)'
    );
    foreach ($budgetDefaults as $category => $amount) {
        $budgetStmt->execute([
            'user_id' => $userId,
            'category' => $category,
            'planned_amount' => $amount,
            'period_month' => $periodMonth,
        ]);
    }

    ok(['message' => 'Регистрация успешна']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
