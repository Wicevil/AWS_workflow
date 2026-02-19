from flask import Flask, jsonify
from flask_cors import CORS
import socket

app = Flask(__name__)
CORS(app)

@app.route('/')
def main():
    return "Backend śmiga i hula"

@app.route('/api/info')
def info():
    hostname = socket.gethostname()
    return jsonify({
        "message": "Nadaje z chmury AWS",
        "server": hostname,
        "status": "active"
    })

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)