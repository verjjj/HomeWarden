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

    ok(['message' => 'Регистрация успешна']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
