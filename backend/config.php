<?php
// Khmer Eats API — shared configuration and helpers.
// (KH) ការកំណត់ និង helper រួមសម្រាប់ API របស់ Khmer Eats។

declare(strict_types=1);

const DB_HOST = '127.0.0.1';
const DB_PORT = 3306;
const DB_NAME = 'khmer_eats';
const DB_USER = 'root';
const DB_PASS = '';

// Built-in administrator, created on first request when missing.
const DEFAULT_ADMIN_EMAIL = 'sopheaktra@123';
const DEFAULT_ADMIN_PASSWORD = '123456';
const DEFAULT_ADMIN_NAME = 'Sopheaktra';

// Allow the Flutter web build (a different port) to call this API.
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Content-Type: application/json; charset=utf-8');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

/** Open (and memoise) the MySQL connection. */
function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $dsn = sprintf(
            'mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4',
            DB_HOST,
            DB_PORT,
            DB_NAME
        );
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
    }
    return $pdo;
}

/** Decode the JSON request body into an array. */
function body(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || $raw === '') {
        return [];
    }
    $data = json_decode($raw, true);
    return is_array($data) ? $data : [];
}

/** Send a JSON response and stop. */
function respond(array $payload, int $status = 200): void
{
    http_response_code($status);
    echo json_encode($payload, JSON_UNESCAPED_UNICODE);
    exit;
}

/** Send a JSON error and stop. */
function fail(string $message, int $status = 400): void
{
    respond(['ok' => false, 'error' => $message], $status);
}

/** Reject any method other than the one expected. */
function require_method(string $method): void
{
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== $method) {
        fail('This endpoint expects ' . $method . '.', 405);
    }
}

/** Create the built-in admin account when it does not exist yet. */
function ensure_default_admin(PDO $pdo): void
{
    $stmt = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
    $stmt->execute([DEFAULT_ADMIN_EMAIL]);
    if ($stmt->fetch()) {
        return;
    }

    $insert = $pdo->prepare(
        'INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)'
    );
    $insert->execute([
        DEFAULT_ADMIN_NAME,
        DEFAULT_ADMIN_EMAIL,
        password_hash(DEFAULT_ADMIN_PASSWORD, PASSWORD_DEFAULT),
        'Admin',
    ]);
}

/** Shape a users row for the client (never exposes the password hash). */
function user_payload(array $row): array
{
    return [
        'name' => (string) $row['name'],
        'email' => (string) $row['email'],
        'role' => (string) $row['role'],
    ];
}

/** Convert an incoming ISO-8601 timestamp into a MySQL DATETIME. */
function to_datetime(?string $value): string
{
    if ($value === null || trim($value) === '') {
        return date('Y-m-d H:i:s');
    }
    $timestamp = strtotime($value);
    if ($timestamp === false) {
        return date('Y-m-d H:i:s');
    }
    return date('Y-m-d H:i:s', $timestamp);
}
