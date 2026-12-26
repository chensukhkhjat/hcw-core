from flask import Flask, render_template_string, request
import requests
import json

app = Flask(__name__)

# आपकी hcw.conf वाली RPC सेटिंग्स यहाँ डालें
RPC_USER = "hcwuser"
RPC_PASSWORD = "your_strong_rpc_password"
RPC_PORT = 9332
RPC_URL = f"http://127.0.0.1:{RPC_PORT}/"

def rpc_call(method, params=[]):
    headers = {'content-type': 'application/json'}
    payload = json.dumps({"jsonrpc": "1.0", "id": "hcw_explorer", "method": method, "params": params})
    try:
        response = requests.post(RPC_URL, headers=headers, data=payload, auth=(RPC_USER, RPC_PASSWORD), timeout=5)
        return response.json().get('result')
    except Exception as e:
        return None

HTML_TEMPLATE = """
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Honest Chain World (HCW) - Block Explorer</title>
    <style>
        body { font-family: Arial, sans-serif; background: #0f172a; color: #f8fafc; margin: 0; padding: 20px; }
        .container { max-width: 900px; margin: auto; }
        .header { text-align: center; padding: 20px; background: #1e293b; border-radius: 10px; border-bottom: 3px solid #22c55e; }
        .header h1 { margin: 0; color: #22c55e; }
        .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 15px; margin: 20px 0; }
        .card { background: #1e293b; padding: 15px; border-radius: 8px; text-align: center; }
        .card h3 { margin: 0; font-size: 14px; color: #94a3b8; }
        .card p { margin: 8px 0 0; font-size: 20px; font-weight: bold; color: #38bdf8; }
        .search-box { display: flex; gap: 10px; margin-bottom: 20px; }
        input { flex: 1; padding: 12px; border-radius: 6px; border: none; background: #1e293b; color: white; }
        button { padding: 12px 20px; border: none; border-radius: 6px; background: #22c55e; color: #0f172a; font-weight: bold; cursor: pointer; }
        table { width: 100%; border-collapse: collapse; background: #1e293b; border-radius: 8px; overflow: hidden; }
        th, td { padding: 12px; text-align: left; border-bottom: 1px solid #334155; font-size: 14px; }
        th { background: #020617; color: #22c55e; }
        .hash { font-family: monospace; color: #cbd5e1; word-break: break-all; }
    </style>
</head>
<body>
<div class="container">
    <div class="header">
        <h1>HONEST CHAIN WORLD (HCW)</h1>
        <p>Independent Layer-1 Proof-of-Work Explorer | Max Supply: 21,000,000 HCW | Zero Pre-mine</p>
    </div>

    <div class="stats">
        <div class="card"><h3>Current Block Height</h3><p>{{ info.blocks if info else 'Offline' }}</p></div>
        <div class="card"><h3>Circulating Supply</h3><p>{{ supply }} HCW</p></div>
        <div class="card"><h3>Difficulty</h3><p>{{ "%.6f"|format(info.difficulty) if info else '0' }}</p></div>
        <div class="card"><h3>Algorithm</h3><p>SHA-256 (ASERT)</p></div>
    </div>

    <form class="search-box" method="GET">
        <input type="text" name="q" placeholder="Enter Block Height (e.g. 0, 1) or Block Hash..." required>
        <button type="submit">Search</button>
    </form>

    {% if searched_block %}
    <div class="card" style="text-align: left; margin-bottom: 20px;">
        <h3 style="color:#22c55e;">Block #{{ searched_block.height }} Details</h3>
        <p style="font-size:14px;" class="hash"><strong>Hash:</strong> {{ searched_block.hash }}</p>
        <p style="font-size:14px;"><strong>Transactions:</strong> {{ searched_block.nTx }} | <strong>Nonce:</strong> {{ searched_block.nonce }}</p>
    </div>
    {% endif %}

    <table>
        <thead>
            <tr>
                <th>Height</th>
                <th>Block Hash</th>
                <th>Tx Count</th>
                <th>Size (Bytes)</th>
            </tr>
        </thead>
        <tbody>
            {% for b in recent_blocks %}
            <tr>
                <td><strong>#{{ b.height }}</strong></td>
                <td class="hash">{{ b.hash }}</td>
                <td>{{ b.nTx }}</td>
                <td>{{ b.size }}</td>
            </tr>
            {% endfor %}
        </tbody>
    </table>
</div>
</body>
</html>
"""

@app.route("/", methods=["GET"])
def index():
    info = rpc_call("getblockchaininfo")
    recent_blocks = []
    searched_block = None
    supply = 0

    if info:
        height = info.get("blocks", 0)
        supply = (height + 1) * 50  # 50 HCW प्रति ब्लॉक
        for h in range(height, max(-1, height - 10), -1):
            b_hash = rpc_call("getblockhash", [h])
            if b_hash:
                b_data = rpc_call("getblock", [b_hash])
                if b_data:
                    recent_blocks.append(b_data)

        query = request.args.get("q")
        if query:
            query = query.strip()
            if query.isdigit():
                b_hash = rpc_call("getblockhash", [int(query)])
                if b_hash:
                    searched_block = rpc_call("getblock", [b_hash])
            else:
                searched_block = rpc_call("getblock", [query])

    return render_template_string(HTML_TEMPLATE, info=info, recent_blocks=recent_blocks, searched_block=searched_block, supply=supply)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
