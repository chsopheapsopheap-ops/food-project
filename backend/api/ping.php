<?php
// GET /api/ping — health check used by the app to detect the backend.
// (KH) ពិនិត្យសុខភាព API ដើម្បីឱ្យកម្មវិធីដឹងថា backend ដំណើរការ។

require __DIR__ . '/../config.php';

$connected = true;
try {
    db()->query('SELECT 1');
} catch (Throwable $error) {
    $connected = false;
}

respond([
    'ok' => true,
    'database' => $connected,
    'time' => date('c'),
]);
