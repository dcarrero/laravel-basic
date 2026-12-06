# Python, standard library only. One thread per connection, reads the CSV on every request.
import csv, html
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

class Users(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/users":
            self.send_response(404); self.send_header("Content-Length", "0"); self.end_headers(); return
        with open("/data/users.csv", newline="") as f:
            rows = [r for r in csv.DictReader(f) if r.get("id")]
        e = html.escape
        body = "".join(
            f'<tr><td>{r["id"]}</td><td><a href="/users/{r["id"]}">{e(r["name"])}</a></td>'
            f'<td>{e(r["machine"])}</td><td>{e(r["since"])}</td></tr>' for r in rows)
        page = ('<!doctype html><html><head><meta charset="utf-8"><title>Users</title></head><body>'
                f'<h1>LIST USERS ({len(rows)} ROWS)</h1><table><tr><th>ID</th><th>NAME</th><th>MACHINE</th>'
                f'<th>SINCE</th></tr>{body}</table></body></html>').encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(page)))
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(page)

    def log_message(self, *args):
        pass

ThreadingHTTPServer(("0.0.0.0", 8000), Users).serve_forever()
