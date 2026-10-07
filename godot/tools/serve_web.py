# Serves the web build for a phone test: run it from godot/build/web. It adds the
# headers Godot's web build needs and sends the big files compressed.
import http.server, functools, gzip, os, email.utils

ZIP = (".wasm", ".pck", ".js", ".html")
cache = {}


def gzipped(path):
    st = os.stat(path)
    key = (path, st.st_mtime, st.st_size)
    if key not in cache:
        with open(path, "rb") as f:
            cache[key] = gzip.compress(f.read(), 6)
    return cache[key], st


class H(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        # The phone may keep a copy, but must ask whether it changed
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def do_GET(self):
        path = self.translate_path(self.path)
        if path.endswith(ZIP) and os.path.isfile(path) and "gzip" in self.headers.get("Accept-Encoding", ""):
            body, st = gzipped(path)
            stamp = email.utils.formatdate(st.st_mtime, usegmt=True)
            if self.headers.get("If-Modified-Since") == stamp:
                self.send_response(304)
                self.end_headers()
                return
            self.send_response(200)
            self.send_header("Content-Type", self.guess_type(path))
            self.send_header("Content-Encoding", "gzip")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Last-Modified", stamp)
            self.end_headers()
            self.wfile.write(body)
            return
        super().do_GET()


http.server.ThreadingHTTPServer(("127.0.0.1", 8060), functools.partial(H, directory=".")).serve_forever()
