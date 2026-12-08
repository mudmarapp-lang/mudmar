<?php

// Run with: php scripts/provision-database.php postgres
// The existing administrator password is read from POSTGRES_ADMIN_PASSWORD in .env.
require dirname(__DIR__).'/vendor/autoload.php';

$path = dirname(__DIR__).'/.env';
$envText = file_get_contents($path);
$env = Dotenv\Dotenv::parse($envText);
$admin = $argv[1] ?? $env['POSTGRES_ADMIN_USERNAME'] ?? $env['DB_USERNAME'] ?? 'postgres';
$password = $env['POSTGRES_ADMIN_PASSWORD'] ?? $env['DB_PASSWORD'] ?? null;
if (! $password) {
    fwrite(STDERR, "Set POSTGRES_ADMIN_PASSWORD temporarily in .env.\n");
    exit(1);
}
$host = $env['DB_HOST'] ?? '127.0.0.1';
$port = $env['DB_PORT'] ?? '5433';
try {
    $pdo = new PDO("pgsql:host=$host;port=$port;dbname=postgres", $admin, $password, [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
    $suffix = date('YmdHis');
    $database = 'mudmar';
    $role = 'mudmar_app';
    $reuse = in_array('--reuse-empty', $argv, true);
    if ($reuse) {
        $database = $env['DB_DATABASE'];
        if (! preg_match('/^[a-zA-Z_][a-zA-Z0-9_]*$/D', $database)) {
            throw new RuntimeException('Invalid database identifier');
        }
        $target = new PDO("pgsql:host=$host;port=$port;dbname=$database", $admin, $password, [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
        $objects = $target->query("SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname NOT IN ('pg_catalog','information_schema') AND n.nspname NOT LIKE 'pg_toast%'")->fetchColumn();
        if ((int) $objects !== 0) {
            throw new RuntimeException('Refusing to reuse a database containing objects');
        }
    } else {
        $q = $pdo->prepare('SELECT 1 FROM pg_database WHERE datname = ?');
        $q->execute([$database]);
        if ($q->fetchColumn()) {
            $database .= '_'.$suffix;
        }
    }
    $q = $pdo->prepare('SELECT 1 FROM pg_roles WHERE rolname = ?');
    $q->execute([$role]);
    if ($q->fetchColumn()) {
        $role .= '_'.$suffix;
    }
    $appPassword = bin2hex(random_bytes(32));
    // Identifiers are locally generated; secrets are quoted and never printed or passed as CLI arguments.
    $pdo->exec('CREATE ROLE "'.$role.'" LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD '.$pdo->quote($appPassword));
    try {
        if ($reuse) {
            $pdo->exec('ALTER DATABASE "'.$database.'" OWNER TO "'.$role.'"');
        } else {
            $pdo->exec('CREATE DATABASE "'.$database.'" OWNER "'.$role.'" ENCODING \'UTF8\'');
        }
    } catch (Throwable $e) {
        $pdo->exec('DROP ROLE "'.$role.'"');
        throw $e;
    }
    $pdo->exec('ALTER ROLE "'.$role.'" SET timezone TO \'Asia/Riyadh\'');
    $pdo->exec('ALTER DATABASE "'.$database.'" SET timezone TO \'Asia/Riyadh\'');
    $values = ['DB_CONNECTION' => 'pgsql', 'DB_HOST' => $host, 'DB_PORT' => $port, 'DB_DATABASE' => $database, 'DB_USERNAME' => $role, 'DB_PASSWORD' => $appPassword];
    foreach ($values as $key => $value) {
        $replacement = $key.'='.$value;
        if (preg_match('/^'.preg_quote($key, '/').'=.*/m', $envText)) {
            $envText = preg_replace('/^'.preg_quote($key, '/').'=.*/m', $replacement, $envText);
        } else {
            $envText .= "\n".$replacement;
        }
    }
    $envText = preg_replace('/^POSTGRES_ADMIN_(PASSWORD|USERNAME)=.*\R?/m', '', $envText);
    $temp = $path.'.provisioning';
    file_put_contents($temp, $envText);
    chmod($temp, 0600);
    rename($temp, $path);
    echo "Created database: $database\nCreated application user: $role\nGenerated password saved privately in .env. Temporary administrator credentials removed.\n";
} catch (Throwable $e) {
    // PDO messages can include SQL with passwords; never emit the exception text here.
    fwrite(STDERR, "Database provisioning failed. Verify the administrator login and CREATE ROLE / CREATE DATABASE permissions. No credentials were printed.\n");
    exit(1);
}
