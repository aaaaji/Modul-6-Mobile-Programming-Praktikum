"""API demo Teman Memasak. Python 3.10+, tanpa paket tambahan."""
import argparse
import hashlib
import hmac
import json
import os
from pathlib import Path
import secrets
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = Path(__file__).resolve().parent.parent
USERNAME = os.environ.get('DEMO_USERNAME', 'chef')
SALT = secrets.token_bytes(16)
PASSWORD_HASH = hashlib.pbkdf2_hmac('sha256', os.environ.get('DEMO_PASSWORD', 'masak123').encode(), SALT, 100_000)
SESSION_SECONDS = 86400
SESSIONS = {}
LOCK = threading.Lock()


class Handler(BaseHTTPRequestHandler):
    def respond(self, status, data):
        body = json.dumps(data, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        # CORS untuk Flutter web lokal; tidak menggunakan cookie browser.
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type, Authorization')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self):
        self.respond(200, {})

    def session(self):
        token = self.headers.get('Authorization', '').removeprefix('Bearer ')
        now = time.time()
        with LOCK:
            for expired in [key for key, value in SESSIONS.items() if value['expires'] <= now]:
                del SESSIONS[expired]
            session = SESSIONS.get(token)
        if session is None:
            self.respond(401, {'error': 'Sesi tidak valid atau kedaluwarsa. Silakan masuk kembali.'})
            return None
        return token

    def do_GET(self):
        path = self.path.split('?')[0]
        if path == '/api/health':
            return self.respond(200, {'status': 'ok'})
        if path not in ('/api/recipes', '/api/me'):
            return self.respond(404, {'error': 'Endpoint tidak ditemukan.'})
        if self.session() is None:
            return
        if path == '/api/me':
            return self.respond(200, {'user': {'username': USERNAME}})
        recipes = json.loads((ROOT / 'assets/data/recipes.json').read_text(encoding='utf-8'))
        self.respond(200, {'recipes': recipes})

    def do_POST(self):
        if self.path not in ('/api/login', '/api/logout'):
            return self.respond(404, {'error': 'Endpoint tidak ditemukan.'})
        try:
            length = int(self.headers.get('Content-Length', '0'))
            if length < 0 or length > 4096:
                return self.respond(413, {'error': 'Ukuran permintaan tidak valid.'})
            data = json.loads(self.rfile.read(length))
            if not isinstance(data, dict):
                raise ValueError()
        except (ValueError, UnicodeDecodeError):
            return self.respond(400, {'error': 'JSON tidak valid.'})
        if self.path == '/api/logout':
            token = self.session()
            if token is not None:
                with LOCK:
                    SESSIONS.pop(token, None)
                self.respond(200, {'message': 'Berhasil keluar.'})
            return
        username, password = data.get('username'), data.get('password')
        if not isinstance(username, str) or not isinstance(password, str):
            return self.respond(400, {'error': 'Username dan password wajib diisi.'})
        password_hash = hashlib.pbkdf2_hmac('sha256', password.encode(), SALT, 100_000)
        if username != USERNAME or not hmac.compare_digest(password_hash, PASSWORD_HASH):
            return self.respond(401, {'error': 'Username atau password salah.'})
        token = secrets.token_urlsafe(32)
        with LOCK:
            SESSIONS[token] = {'expires': time.time() + SESSION_SECONDS}
        self.respond(200, {'token': token, 'expiresIn': SESSION_SECONDS, 'user': {'username': USERNAME}})


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--host', default='0.0.0.0')
    parser.add_argument('--port', type=int, default=8000)
    args = parser.parse_args()
    print(f'Teman Memasak API berjalan di port {args.port}', flush=True)
    ThreadingHTTPServer((args.host, args.port), Handler).serve_forever()
