# Honest Chain World (HCW) — `hcw-core`

**Honest Chain World (HCW)** is a pure peer-to-peer electronic cash system and an independent Layer-1 Proof-of-Work blockchain network built for transparency, decentralization, and fair distribution.

---

## Core Network Specifications

| Parameter | Specification |
| :--- | :--- |
| **Network Name** | Honest Chain World |
| **Ticker / Symbol** | `HCW` |
| **Smallest Unit** | `chain` (`1 HCW = 100,000,000 chain`) |
| **Consensus Algorithm** | SHA-256 Proof-of-Work (PoW) |
| **Difficulty Adjustment** | Cumulative ASERT (2-Day Half-Life + 2-Hour Emergency Drop) |
| **Maximum Supply** | `21,000,000 HCW` |
| **Initial Block Reward** | `50 HCW` (Halving every `210,000` blocks) |
| **Target Block Time** | `10 Minutes` (`600 seconds`) |
| **Pre-mine / Founder Allocation** | `0 HCW` (100% Fair Launch via Mining) |
| **Default P2P Port** | `9333` |
| **Default RPC Port** | `9332` |
| **Address Prefixes** | Legacy: `H...` (Version `40`) \| Bech32: `hc1q...` |

---

## Quick Start & Build Guide (Ubuntu / Linux)

### Option 1: Compile & Run Standalone C++ Node (`hcw_node.cpp`)
1. Install required build dependencies:
   ```bash
   sudo apt update && sudo apt install -y build-essential libssl-dev make
   ```
2. Build using `Makefile`:
   ```bash
   make
   ```
3. Run the HCW node and miner:
   ```bash
   ./hcw_node
   ```

### Option 2: Full Node & Auto-Miner Deployment (`setup_hcw.sh`)
To deploy a full node daemon (`hcwd`), CLI (`hcw-cli`), and 24x7 background miner on an Ubuntu VPS:
```bash
chmod +x setup_hcw.sh
./setup_hcw.sh
```

---

## Configuration (`hcw.conf.example`)
Copy `hcw.conf.example` to your data directory and set a strong RPC password before starting the node daemon:
```ini
server=1
rpcuser=hcwadmin
rpcpassword=CHANGE_THIS_TO_STRONG_PASSWORD
rpcallowip=127.0.0.1
listen=1
port=9333
rpcport=9332
```

---

## Security & License
* **Security Policy:** Please review [SECURITY.md](SECURITY.md) before reporting vulnerabilities.
* **License:** Distributed under the MIT License. See [LICENCE](LICENCE) for details.
