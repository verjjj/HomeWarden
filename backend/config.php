<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

const DB_HOST = '127.0.0.1';
const DB_PORT = 3306;
const DB_NAME = 'homewarden_db';
const DB_USER = 'root';
const DB_PASS = '';

function getDbConnection(): PDO
{
    $dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=utf8mb4';
    return new PDO($dsn, DB_USER, DB_PASS, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]);
}

function readJsonBody(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return [];
    }
    $data = json_decode($raw, true);
    return is_array($data) ? $data : [];
}

function fail(string $message, int $status = 400): void
{
    http_response_code($status);
    echo json_encode([
        'ok' => false,
        'message' => $message,
    ], JSON_UNESCAPED_UNICODE);
    exit;
}

function ok(array $payload = []): void
{
    http_response_code(200);
    echo json_encode(array_merge(['ok' => true], $payload), JSON_UNESCAPED_UNICODE);
    exit;
}

function getUserIdByEmail(PDO $pdo, string $email): int
{
    $stmt = $pdo->prepare('SELECT id FROM users WHERE email = :email LIMIT 1');
    $stmt->execute(['email' => trim($email)]);
    $row = $stmt->fetch();
    if (!$row || !isset($row['id'])) {
        fail('Пользователь не найден', 404);
    }
    return (int)$row['id'];
}

function tableHasColumn(PDO $pdo, string $table, string $column): bool
{
    $stmt = $pdo->prepare(
        'SELECT COUNT(*) AS cnt
         FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = :schema
           AND TABLE_NAME = :table
           AND COLUMN_NAME = :column'
    );
    $stmt->execute([
        'schema' => DB_NAME,
        'table' => $table,
        'column' => $column,
    ]);
    $row = $stmt->fetch();
    return isset($row['cnt']) && (int)$row['cnt'] > 0;
}

/** @param array<int, array<string, mixed>> $rows */
function attachClientIds(array $rows, string $prefix): array
{
    foreach ($rows as &$row) {
        if (empty($row['client_id']) && isset($row['id'])) {
            $row['client_id'] = $prefix . '-' . $row['id'];
        }
    }
    unset($row);
    return $rows;
}
