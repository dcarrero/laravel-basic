<?php
// PHP's built-in server (php -S), no framework. Reads the CSV on every request.
if (parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) !== '/users') { http_response_code(404); return; }
$f = fopen('/data/users.csv', 'r');
fgetcsv($f, escape: '');
$rows = '';
$n = 0;
$e = fn($s) => htmlspecialchars($s, ENT_QUOTES, 'UTF-8');
while (($r = fgetcsv($f, escape: '')) !== false) {
    if (!isset($r[0]) || $r[0] === '' || $r[0] === null) continue;
    $n++;
    $rows .= "<tr><td>{$r[0]}</td><td><a href=\"/users/{$r[0]}\">{$e($r[1])}</a></td><td>{$e($r[3])}</td><td>{$e($r[4])}</td></tr>";
}
fclose($f);
header('Content-Type: text/html; charset=utf-8');
header('Connection: close');
echo "<!doctype html><html><head><meta charset=\"utf-8\"><title>Users</title></head><body><h1>LIST USERS ($n ROWS)</h1><table><tr><th>ID</th><th>NAME</th><th>MACHINE</th><th>SINCE</th></tr>$rows</table></body></html>";
