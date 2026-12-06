// Node.js, standard library only. One event loop, reads the CSV on every request.
const http = require("http");
const fs = require("fs");
const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
http.createServer((req, res) => {
  if (req.url !== "/users") { res.writeHead(404, { "Content-Length": 0, Connection: "close" }); return res.end(); }
  const rows = fs.readFileSync("/data/users.csv", "utf8").split("\n").slice(1).filter(Boolean).map((l) => l.split(","));
  const body = rows.map(([id, name, , machine, since]) =>
    `<tr><td>${id}</td><td><a href="/users/${id}">${esc(name)}</a></td><td>${esc(machine)}</td><td>${esc(since)}</td></tr>`).join("");
  const page = `<!doctype html><html><head><meta charset="utf-8"><title>Users</title></head><body><h1>LIST USERS (${rows.length} ROWS)</h1><table><tr><th>ID</th><th>NAME</th><th>MACHINE</th><th>SINCE</th></tr>${body}</table></body></html>`;
  res.writeHead(200, { "Content-Type": "text/html; charset=utf-8", "Content-Length": Buffer.byteLength(page), Connection: "close" });
  res.end(page);
}).listen(8000, "0.0.0.0");
