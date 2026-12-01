from flask import Flask, jsonify
import socket

app = Flask(__name__)


@app.route("/")
def index():
    return jsonify(message="shop API", pod=socket.gethostname())


@app.route("/health")
def health():
    return jsonify(status="ok")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)