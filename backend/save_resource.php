<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'save_resource.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$clientId = trim((string)($input['client_id'] ?? ''));
$name = trim((string)($input['name'] ?? ''));
$category = trim((string)($input['category'] ?? ''));
$unit = trim((string)($input['unit'] ?? ''));
$quantity = (float)($input['quantity'] ?? 0);
$criticalLevel = (float)($input['critical_level'] ?? 0);
$expiryDate = $input['expiry_date'] ?? null;

if ($email === '' || $clientId === '' || $name === '' || $category === '' || $unit === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);

    $stmt = $pdo->prepare(
        'INSERT INTO resources (user_id, client_id, name, category, unit, quantity, critical_level, expiry_date)
         VALUES (:user_id, :client_id, :name, :category, :unit, :quantity, :critical_level, :expiry_date)
         ON DUPLICATE KEY UPDATE
           name = VALUES(name),
           category = VALUES(category),
           unit = VALUES(unit),
           quantity = VALUES(quantity),
           critical_level = VALUES(critical_level),
           expiry_date = VALUES(expiry_date)'
    );
    $stmt->execute([
        'user_id' => $userId,
        'client_id' => $clientId,
        'name' => $name,
        'category' => $category,
        'unit' => $unit,
        'quantity' => $quantity,
        'critical_level' => $criticalLevel,
        'expiry_date' => ($expiryDate === null || trim((string)$expiryDate) === '') ? null : $expiryDate,
    ]);

    ok(['message' => 'Ресурс сохранен']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
