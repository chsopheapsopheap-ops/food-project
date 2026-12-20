<?php
// POST /api/login — verify credentials against MySQL.
// (KH) ផ្ទៀងផ្ទាត់ព័ត៌មានចូលប្រើជាមួយ MySQL។

require __DIR__ . '/../config.php';

require_method('POST');

$data = body();
$email = trim((string) ($data['email'] ?? ''));
$password = (string) ($data['password'] ?? '');

if ($email === '' || $password === '') {
    fail('Email and password are required.');
}

$pdo = db();
ensure_default_admin($pdo);

$stmt = $pdo->prepare(
    'SELECT name, email, password, role FROM users WHERE email = ? LIMIT 1'
);
$stmt->execute([$email]);
$row = $stmt->fetch();

if (!$row) {
    fail('No account found for "' . $email . '"', 404);
}
if (!password_verify($password, (string) $row['password'])) {
    fail('Incorrect password. Please try again.', 401);
}

respond(['ok' => true, 'user' => user_payload($row)]);
