"""Imite la connexion anonyme de Supabase et transmet /rest/v1 à PostgREST. Pour les essais en local seulement."""
import base64, hashlib, hmac, json, os, subprocess, sys, time, urllib.error, urllib.request, uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT, PORT_API, BASE = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
SECRET = os.environ["SECRET_LOCAL"].encode()


def sql(requete):
    return subprocess.run(["psql", BASE, "-qtAc", requete], capture_output=True, text=True, check=True).stdout.strip()


def jeton(compte):
    def b64(octets):
        return base64.urlsafe_b64encode(octets).rstrip(b"=")
    corps = b64(b'{"alg":"HS256","typ":"JWT"}') + b"." + b64(json.dumps(
        {"sub": compte, "role": "authenticated", "exp": int(time.time()) + 3600}).encode())
    return (corps + b"." + b64(hmac.new(SECRET, corps, hashlib.sha256).digest())).decode()


class Passerelle(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass

    def repondre(self, code, corps):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(corps)))
        self.end_headers()
        self.wfile.write(corps)

    def session(self, compte, renouveler):
        self.repondre(200, json.dumps({"access_token": jeton(compte), "refresh_token": renouveler,
                                       "expires_in": 3600, "user": {"id": compte}}).encode())

    def do_POST(self):
        corps = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if self.path.startswith("/auth/v1/signup"):
            renouveler = uuid.uuid4().hex
            self.session(sql(f"insert into auth.users (jeton) values ('{renouveler}') returning id"), renouveler)
        elif self.path.startswith("/auth/v1/token"):
            try:
                ancien = uuid.UUID(json.loads(corps)["refresh_token"]).hex
            except (ValueError, KeyError):
                ancien = ""
            nouveau = uuid.uuid4().hex
            compte = sql(f"update auth.users set jeton = '{nouveau}' where jeton = '{ancien}' returning id")
            if compte:
                self.session(compte, nouveau)
            else:
                self.repondre(400, b'{"error_code":"refresh_token_not_found"}')
        elif self.path.startswith("/rest/v1/"):
            requete = urllib.request.Request(f"http://127.0.0.1:{PORT_API}{self.path[8:]}", corps, method="POST")
            for nom in ("Content-Type", "Authorization"):
                if self.headers.get(nom):
                    requete.add_header(nom, self.headers[nom])
            try:
                with urllib.request.urlopen(requete) as reponse:
                    self.repondre(reponse.status, reponse.read())
            except urllib.error.HTTPError as erreur:
                self.repondre(erreur.code, erreur.read())
        else:
            self.repondre(404, b"{}")


ThreadingHTTPServer(("127.0.0.1", PORT), Passerelle).serve_forever()
