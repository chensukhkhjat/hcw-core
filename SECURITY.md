# Security Policy — Honest Chain World (HCW)

## Network & Consensus Security
- **Decentralized Architecture:** Honest Chain World (HCW) has no central admin keys, kill switches, or wallet-freezing capabilities.
- **Proof-of-Work (SHA-256):** Secured by SHA-256 mining and ASERT difficulty adjustment to protect against timestamp manipulation and sudden hash-rate drops.
- **Open-Source Verification:** All node setup scripts and consensus rules are publicly auditable in this repository.

## Best Practices for Node Operators
If you are running an HCW node (`hcwd`), follow these security guidelines:
1. **RPC Security:** Never expose your RPC port (`9332`) to the public internet. Keep RPC bound to `127.0.0.1` (localhost) and use a strong, randomly generated `rpcpassword`.
2. **Wallet Backup:** Regularly back up your `wallet.dat` file to an offline, encrypted storage device. Never share your private keys or seed phrases.
3. **Firewall Configuration:** Only allow incoming connections on the P2P port (`9333`) using `ufw` or your server firewall.

## Reporting a Vulnerability
If you discover a security vulnerability in the HCW node software or setup scripts, please report it responsibly by opening a private security advisory on GitHub instead of disclosing it publicly before a patch is available.
