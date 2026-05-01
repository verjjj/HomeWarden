<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok([
        'message' => 'login.php доступен. Используйте POST с полями email и password.',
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

try {
    $pdo = getDbConnection();

    $stmt = $pdo->prepare('SELECT id, email, password_hash FROM users WHERE email = :email LIMIT 1');
    $stmt->execute(['email' => $email]);
    $user = $stmt->fetch();

    if (!$user) {
        fail('Пользователь не найден', 404);
    }

    $hash = (string)($user['password_hash'] ?? '');
    if (!password_verify($password, $hash)) {
        fail('Неверный пароль', 401);
    }

    ok([
        'message' => 'Вход выполнен',
        'user' => [
            'id' => (int)$user['id'],
            'email' => (string)$user['email'],
        ],
    ]);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
