<?php
// Restricted to the independently authored disposable synthetic demo.
if (PHP_SAPI !== 'cli' || getenv('CI_ENV') !== 'development') {
    fwrite(STDERR, "Demo seeding is restricted to development CLI.\n");
    exit(1);
}
$password = getenv('SCHOOLERP_DEMO_ADMIN_PASSWORD');
if (!is_string($password) || strlen($password) < 24) {
    fwrite(STDERR, "A random demo admin password is required.\n");
    exit(1);
}
$host = getenv('SCHOOLERP_DB_HOST');
$name = getenv('SCHOOLERP_DB_NAME');
$user = getenv('SCHOOLERP_DB_USER');
$dbpass = getenv('SCHOOLERP_DB_PASSWORD');
if (!$host || !$name || !$user || !$dbpass) {
    fwrite(STDERR, "Explicit demo DB settings are required.\n");
    exit(1);
}
$email = 'cloud-demo@school.invalid';
try {
    $pdo = new PDO(
        'mysql:host='.$host.';dbname='.$name.';charset=utf8mb4',
        $user, $dbpass,
        array(PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION)
    );
    // Refuse to seed an arbitrary existing DB; only the declared three
    // independently authored tables and at most one synthetic admin are allowed.
    $tables = $pdo->query("SHOW FULL TABLES")->fetchAll(PDO::FETCH_NUM);
    $expected = array('admin','demo_schema_marker','student');
    $actual = array_column($tables, 0);
    sort($actual);
    if ($actual !== $expected ||
        $pdo->query("SELECT version FROM demo_schema_marker")->fetchAll(PDO::FETCH_COLUMN) !== array('schoolerp-independent-demo-v1') ||
        (int)$pdo->query("SELECT COUNT(*) FROM student")->fetchColumn() !== 0 ||
        (int)$pdo->query("SELECT COUNT(*) FROM admin")->fetchColumn() > 1) {
        throw new RuntimeException('Unexpected demo schema');
    }
    $check = $pdo->prepare('SELECT admin_password FROM admin WHERE admin_email = ? LIMIT 1');
    $check->execute(array($email));
    $stored = $check->fetchColumn();
    if ($stored !== false) {
        if (!password_verify($password, $stored)) {
            throw new RuntimeException('Existing demo password mismatch');
        }
    } else {
        if ((int)$pdo->query("SELECT COUNT(*) FROM admin")->fetchColumn() !== 0) {
            throw new RuntimeException('Unexpected existing account');
        }
        $insert = $pdo->prepare('INSERT INTO admin (admin_email, admin_password, admin_name) VALUES (?, ?, ?)');
        $insert->execute(array($email, password_hash($password, PASSWORD_DEFAULT), 'Cloud Demo Administrator'));
    }
    echo "Independent synthetic demo admin ready; no historical rows imported.\n";
} catch (Exception $exception) {
    fwrite(STDERR, "Demo schema/credential gate failed; use a fresh synthetic checkout.\n");
    exit(1);
}
