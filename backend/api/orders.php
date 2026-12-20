<?php
// /api/orders
//   GET  ?email=...  — the account's own orders, newest first.
//   POST             — save one completed order (idempotent by invoice).
// (KH) អាន និងរក្សាទុកការបញ្ជាទិញក្នុង MySQL។

require __DIR__ . '/../config.php';

$pdo = db();

// Older local installs may already have the orders table without buyer fields.
foreach ([
    'customer_name' => "VARCHAR(120) NOT NULL DEFAULT ''",
    'customer_phone' => "VARCHAR(40) NOT NULL DEFAULT ''",
] as $column => $definition) {
    $check = $pdo->query("SHOW COLUMNS FROM orders LIKE " . $pdo->quote($column));
    if (!$check->fetch()) {
        $pdo->exec("ALTER TABLE orders ADD COLUMN {$column} {$definition}");
    }
}

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
    $email = trim((string) ($_GET['email'] ?? ''));
    if ($email === '') {
        fail('email is required.');
    }

    $scope = (string) ($_GET['scope'] ?? '');
    if ($scope === 'all') {
        $adminEmail = trim((string) ($_SERVER['HTTP_X_ADMIN_EMAIL'] ?? ''));
        $adminPassword = (string) ($_SERVER['HTTP_X_ADMIN_PASSWORD'] ?? '');
        $roleStmt = $pdo->prepare(
            'SELECT role, password FROM users WHERE email = ? LIMIT 1'
        );
        $roleStmt->execute([$adminEmail]);
        $admin = $roleStmt->fetch();
        if (!$admin
            || strtolower((string) $admin['role']) !== 'admin'
            || !password_verify($adminPassword, (string) $admin['password'])
            || strcasecmp($adminEmail, $email) !== 0) {
            fail('Admin access required.', 403);
        }
        $stmt = $pdo->query(
            'SELECT id, invoice, user_email, subtotal, tax, total, payment_method,
                    cashier, customer_name, customer_phone, created_at
               FROM orders
              ORDER BY created_at DESC, id DESC'
        );
    } else {
        $stmt = $pdo->prepare(
            'SELECT id, invoice, user_email, subtotal, tax, total, payment_method,
                    cashier, customer_name, customer_phone, created_at
               FROM orders
              WHERE user_email = ?
              ORDER BY created_at DESC, id DESC'
        );
        $stmt->execute([$email]);
    }
    $rows = $stmt->fetchAll();

    $itemStmt = $pdo->prepare(
        'SELECT product_id, product_name, price, quantity
           FROM order_items
          WHERE order_id = ?
          ORDER BY id'
    );

    $orders = [];
    foreach ($rows as $row) {
        $itemStmt->execute([$row['id']]);
        $items = [];
        foreach ($itemStmt->fetchAll() as $item) {
            $items[] = [
                'productId' => (int) $item['product_id'],
                'productName' => (string) $item['product_name'],
                'price' => (float) $item['price'],
                'quantity' => (int) $item['quantity'],
            ];
        }

        $orders[] = [
            'id' => (string) $row['invoice'],
            'userEmail' => (string) $row['user_email'],
            'subtotal' => (float) $row['subtotal'],
            'tax' => (float) $row['tax'],
            'total' => (float) $row['total'],
            'paymentMethod' => (string) $row['payment_method'],
            'cashier' => (string) $row['cashier'],
            'customerName' => (string) $row['customer_name'],
            'customerPhone' => (string) $row['customer_phone'],
            'createdAt' => (string) $row['created_at'],
            'items' => $items,
        ];
    }

    respond(['ok' => true, 'orders' => $orders]);
}

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $data = body();
    $invoice = trim((string) ($data['invoice'] ?? ''));
    $email = trim((string) ($data['userEmail'] ?? ''));
    $items = $data['items'] ?? [];

    if ($invoice === '' || $email === '' || !is_array($items) || $items === []) {
        fail('invoice, userEmail and items are required.');
    }

    // Pushing the same order twice must not duplicate it.
    $exists = $pdo->prepare('SELECT id FROM orders WHERE invoice = ? LIMIT 1');
    $exists->execute([$invoice]);
    if ($exists->fetch()) {
        respond(['ok' => true, 'duplicate' => true]);
    }

    $pdo->beginTransaction();
    try {
        $insert = $pdo->prepare(
            'INSERT INTO orders
                (invoice, user_email, subtotal, tax, total, payment_method,
                 cashier, customer_name, customer_phone, created_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $insert->execute([
            $invoice,
            $email,
            (float) ($data['subtotal'] ?? 0),
            (float) ($data['tax'] ?? 0),
            (float) ($data['total'] ?? 0),
            (string) ($data['paymentMethod'] ?? 'Cash'),
            (string) ($data['cashier'] ?? 'Cashier'),
            trim((string) ($data['customerName'] ?? '')),
            trim((string) ($data['customerPhone'] ?? '')),
            to_datetime($data['createdAt'] ?? null),
        ]);
        $orderId = (int) $pdo->lastInsertId();

        $itemInsert = $pdo->prepare(
            'INSERT INTO order_items
                (order_id, product_id, product_name, price, quantity)
             VALUES (?, ?, ?, ?, ?)'
        );
        foreach ($items as $item) {
            $itemInsert->execute([
                $orderId,
                (int) ($item['productId'] ?? 0),
                (string) ($item['productName'] ?? ''),
                (float) ($item['price'] ?? 0),
                (int) ($item['quantity'] ?? 1),
            ]);
        }

        $pdo->commit();
    } catch (Throwable $error) {
        $pdo->rollBack();
        fail('Could not save the order.', 500);
    }

    respond(['ok' => true], 201);
}

fail('This endpoint expects GET or POST.', 405);
