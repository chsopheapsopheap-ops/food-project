<?php
// POST /api/register — create a staff account in MySQL.
// (KH) បង្កើតគណនីបុគ្គលិកក្នុង MySQL។

require __DIR__ . '/../config.php';

require_method('POST');

$data = body();
$name = trim((string) ($data['name'] ?? ''));
$email = trim((string) ($data['email'] ?? ''));
$password = (string) ($data['password'] ?? '');
$role = 'Cashier';

if ($name === '' || $email === '' || $password === '') {
    fail('Name, email and password are required.');
}
$pdo = db();
ensure_default_admin($pdo);

$stmt = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
$stmt->execute([$email]);
if ($stmt->fetch()) {
    fail('That email already has an account.', 409);
}

$insert = $pdo->prepare(
    'INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)'
);
$insert->execute([
    $name,
    $email,
    password_hash($password, PASSWORD_DEFAULT),
    $role,
]);

respond([
    'ok' => true,
    'user' => ['name' => $name, 'email' => $email, 'role' => $role],
], 201);
