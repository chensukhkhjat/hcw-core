# Honest Chain World (HCW) — Technical Network Parameters

This document defines the immutable consensus and network parameters for the **Honest Chain World (HCW)** Mainnet.

## 1. Network Magic Bytes & Ports
* **Magic Bytes (Mainnet):** `0xf1, 0xc2, 0xb3, 0xd4`
* **P2P Listening Port:** `9333` (Testnet: `19333`)
* **RPC Interface Port:** `9332` (Testnet: `19332`)

## 2. Address Encoding
* **Base58 PUBKEY_ADDRESS:** `40` (Generates addresses starting with `H`)
* **Base58 SCRIPT_ADDRESS:** `5`
* **Base58 SECRET_KEY:** `168`
* **Bech32 Human-Readable Part (HRP):** `hc` (Generates SegWit addresses starting with `hc1q...`)

## 3. Genesis Block Specification
* **Timestamp Message:** `"Honest Chain World (HCW) - Independent Decentralized Network 2027"`
* **Genesis Block Reward:** `50 HCW` (Unspendable / Fair Launch)
* **Target Block Interval:** `600 seconds` (10 minutes)
* **Emergency Difficulty Reset:** Triggers automatically if block time exceeds `7200 seconds` (2 hours).
