import http.client
import json
import threading
import unittest
from http.server import ThreadingHTTPServer
import server


class ApiTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.httpd = ThreadingHTTPServer(('127.0.0.1', 0), server.Handler)
        cls.thread = threading.Thread(target=cls.httpd.serve_forever, daemon=True)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown()
        cls.httpd.server_close()
        cls.thread.join()

    def request(self, method, path, body=None, token=None):
        conn = http.client.HTTPConnection('127.0.0.1', self.httpd.server_port)
        headers = {'Content-Type': 'application/json'}
        if token:
            headers['Authorization'] = f'Bearer {token}'
        conn.request(method, path, body=json.dumps(body) if body is not None else None, headers=headers)
        response = conn.getresponse()
        result = response.status, json.loads(response.read())
        conn.close()
        return result

    def test_login_recipes_logout(self):
        self.assertEqual(self.request('GET', '/api/recipes')[0], 401)
        self.assertEqual(self.request('POST', '/api/login', {'username': 'chef', 'password': 'wrong'})[0], 401)
        status, data = self.request('POST', '/api/login', {'username': 'chef', 'password': 'masak123'})
        self.assertEqual(status, 200)
        token = data['token']
        self.assertEqual(self.request('GET', '/api/me', token=token)[1]['user']['username'], 'chef')
        status, data = self.request('GET', '/api/recipes', token=token)
        self.assertEqual(status, 200)
        self.assertGreater(len(data['recipes']), 0)
        self.assertTrue(all(r['durationMinutes'] > 0 for r in data['recipes']))
        self.assertEqual(self.request('POST', '/api/logout', {}, token)[0], 200)
        self.assertEqual(self.request('GET', '/api/recipes', token=token)[0], 401)

    def test_expired_session_and_bad_input(self):
        server.SESSIONS['expired'] = {'expires': 0}
        self.assertEqual(self.request('GET', '/api/recipes', token='expired')[0], 401)
        self.assertEqual(self.request('POST', '/api/login', [1, 2])[0], 400)
        self.assertEqual(self.request('POST', '/api/login', {'username': 1, 'password': []})[0], 400)
        self.assertEqual(self.request('GET', '/missing')[0], 404)
        self.assertEqual(self.request('OPTIONS', '/api/login')[0], 200)


if __name__ == '__main__':
    unittest.main()
