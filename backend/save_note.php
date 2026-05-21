<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    ok(['message' => 'save_note.php доступен. Используйте POST JSON.']);
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    fail('Метод не поддерживается', 405);
}

$input = readJsonBody();
$email = trim((string)($input['email'] ?? ''));
$clientId = trim((string)($input['client_id'] ?? ''));
$noteDate = trim((string)($input['note_date'] ?? ''));
$noteText = trim((string)($input['note_text'] ?? ''));

if ($email === '' || $noteDate === '' || $noteText === '') {
    fail('Недостаточно данных');
}

try {
    $pdo = getDbConnection();
    $userId = getUserIdByEmail($pdo, $email);

    if (tableHasColumn($pdo, 'calendar_notes', 'client_id') && $clientId !== '') {
        $stmt = $pdo->prepare(
            'INSERT INTO calendar_notes (user_id, client_id, note_date, note_text)
             VALUES (:user_id, :client_id, :note_date, :note_text)
             ON DUPLICATE KEY UPDATE
               note_date = VALUES(note_date),
               note_text = VALUES(note_text)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'client_id' => $clientId,
            'note_date' => $noteDate,
            'note_text' => $noteText,
        ]);
    } else {
        $stmt = $pdo->prepare(
            'INSERT INTO calendar_notes (user_id, note_date, note_text)
             VALUES (:user_id, :note_date, :note_text)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'note_date' => $noteDate,
            'note_text' => $noteText,
        ]);
    }

    ok(['message' => 'Заметка сохранена']);
} catch (Throwable $e) {
    fail('Ошибка сервера: ' . $e->getMessage(), 500);
}
