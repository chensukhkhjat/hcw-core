 sudo systemctl stop hcw-miner hcwd 2>/dev/null || true
pkill -f hcwd || true
rm -rf ~/.bitcoin setup_hcw.sh

cat << 'EOF' > setup_hcw.sh
#!/bin/bash
set -e

echo "=== 1. सिस्टम अपडेट और पैकेज इंस्टॉल हो रहे हैं ==="
sudo apt update && sudo apt install -y build-essential libtool autotools-dev automake pkg-config bsdmainutils python3 git cmake libevent-dev libboost-dev libsqlite3-dev libssl-dev

echo "=== 2. 4GB Swap RAM सेटअप ==="
if [ ! -f /swapfile ]; then
    sudo fallocate -l 4G /swapfile
    sudo chmod 600 /swapfile
    sudo mkswap /swapfile
    sudo swapon /swapfile
    echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
fi

echo "=== 3. सोर्स कोड (hcw-core) डाउनलोड हो रहा है ==="
rm -rf hcw-core
REPO_A="https://github.com"
REPO_B="/bitcoin/bitcoin.git"
git clone --branch v28.0 --depth 1 "${REPO_A}${REPO_B}" hcw-core
cd hcw-core

echo "=== 4. करेंसी नाम (HCW / chain) सेट हो रहा है ==="
sed -i 's/CURRENCY_UNIT = "BTC"/CURRENCY_UNIT = "HCW"/g' src/amount.h
sed -i 's/CURRENCY_ATOM = "sat"/CURRENCY_ATOM = "chain"/g' src/amount.h

echo "=== 5. ASERT डिफिकल्टी (2 घंटे इमरजेंसी ड्रॉप के साथ) लागू हो रहा है ==="
python3 - << 'PY'
with open("src/pow.cpp", "r") as f:
    code = f.read()

start = code.find("unsigned int GetNextWorkRequired(")
end = code.find("unsigned int CalculateNextWorkRequired(")
assert start != -1 and end != -1, "pow.cpp में फंक्शन नहीं मिला"

new_pow = """unsigned int GetNextWorkRequired(const CBlockIndex* pindexLast, const CBlockHeader *pblock, const Consensus::Params& params)
{
    assert(pindexLast != nullptr);
    const arith_uint256 bnPowLimit = UintToArith256(params.powLimit);
    unsigned int nProofOfWorkLimit = bnPowLimit.GetCompact();

    if (params.fPowNoRetargeting || pindexLast->nHeight == 0) return nProofOfWorkLimit;
    if (pblock->GetBlockTime() > pindexLast->GetBlockTime() + (params.nPowTargetSpacing * 12)) return nProofOfWorkLimit;

    const CBlockIndex* pindexAnchor = pindexLast->GetAncestor(0);
    const int64_t nHalfLife = 2 * 24 * 60 * 60;
    const int64_t nTargetSpacing = params.nPowTargetSpacing;
    const int64_t nTimeDiff = pindexLast->GetBlockTime() - pindexAnchor->GetBlockTime();
    const int64_t nHeightDiffActual = pindexLast->nHeight - pindexAnchor->nHeight;

    int64_t exponent = ((nTimeDiff - nTargetSpacing * nHeightDiffActual) * 65536) / nHalfLife;
    int64_t shifts = exponent >> 16;
    uint64_t frac = static_cast<uint64_t>(exponent - (shifts << 16));

    uint64_t factor = 65536 + ((
        + 195766423245049ULL * frac
        + 971821376ULL * frac * frac
        + 5127ULL * frac * frac * frac
        + (1ULL << 47)
    ) >> 48);

    arith_uint256 bnNew = bnPowLimit * factor;
    shifts -= 16;
    if (shifts < 0) bnNew >>= -shifts;
    else if (shifts > 0) {
        const arith_uint256 bnMax = ~arith_uint256(0) >> shifts;
        if (bnNew > bnMax) return nProofOfWorkLimit;
        bnNew <<= shifts;
    }

    if (bnNew == 0) return 1;
    if (bnNew > bnPowLimit) bnNew = bnPowLimit;
    return bnNew.GetCompact();
}

"""
code = code[:start] + new_pow + code[end:]
with open("src/pow.cpp", "w") as f:
    f.write(code)
PY

echo "=== 6. नया Genesis Block और नेटवर्क पैरामीटर सेट हो रहे हैं ==="
python3 - << 'PY'
import hashlib, struct, re, os

def sha256d(b):
    return hashlib.sha256(hashlib.sha256(b).digest()).digest()

def mine_genesis(psz_timestamp, n_time, n_bits):
    pubkey = bytes.fromhex("04678afdb0fe5548271967f1a67130b7105cd6a828e03909a67962e0ea1f61deb649f6bc3f4cef38c4f35504e51ec112de5c384df7ba0b8d578a4c702b6bf11d5f")
    script_sig = b"\x04\xff\xff\x00\x1d\x01\x04" + bytes([len(psz_timestamp)]) + psz_timestamp.encode("utf-8")
    tx_in = b"\x00"*32 + b"\xff\xff\xff\xff" + bytes([len(script_sig)]) + script_sig + b"\xff\xff\xff\xff"
    script_pubkey = bytes([len(pubkey)]) + pubkey + b"\xac"
    tx_out = struct.pack("<Q", 50 * 100000000) + bytes([len(script_pubkey)]) + script_pubkey
    tx = struct.pack("<I", 1) + b"\x01" + tx_in + b"\x01" + tx_out + struct.pack("<I", 0)
    merkle_root = sha256d(tx)
    merkle_hex = merkle_root[::-1].hex()

    exp = n_bits >> 24
    mant = n_bits & 0xffffff
    target = mant * (1 << (8 * (exp - 3)))

    nonce = 0
    while True:
        header = struct.pack("<I32s32sIII", 1, b"\x00"*32, merkle_root, n_time, n_bits, nonce)
        h = int.from_bytes(sha256d(header), "little")
        if h <= target:
            return nonce, sha256d(header)[::-1].hex(), merkle_hex
        nonce += 1

msg = "Honest Chain World (HCW) - Independent Decentralized Network 2027"
t_main, t_test, t_reg = 1766534400, 1766534401, 1766534402
bits, bits_reg = 0x1e0ffff0, 0x207fffff

nonce_m, hash_m, merkle_m = mine_genesis(msg, t_main, bits)
nonce_t, hash_t, merkle_t = mine_genesis(msg, t_test, bits)
nonce_r, hash_r, merkle_r = mine_genesis(msg, t_reg, bits_reg)

cp_path = "src/kernel/chainparams.cpp" if os.path.exists("src/kernel/chainparams.cpp") else "src/chainparams.cpp"
with open(cp_path, "r") as f:
    cp = f.read()

cp = cp.replace('const char* pszTimestamp = "The Times 03/Jan/2009 Chancellor on brink of second bailout for banks";', f'const char* pszTimestamp = "{msg}";')
cp = cp.replace('00000000ffffffffffffffffffffffffffffffffffffffffffffffffffffffff', '00000fffffffffffffffffffffffffffffffffffffffffffffffffffffffffff')
cp = cp.replace("pchMessageStart[0] = 0xf9;", "pchMessageStart[0] = 0xf1;")
cp = cp.replace("pchMessageStart[1] = 0xbe;", "pchMessageStart[1] = 0xc2;")
cp = cp.replace("pchMessageStart[2] = 0xb4;", "pchMessageStart[2] = 0xb3;")
cp = cp.replace("pchMessageStart[3] = 0xd9;", "pchMessageStart[3] = 0xd4;")
cp = cp.replace("nDefaultPort = 8333;", "nDefaultPort = 9333;")
cp = cp.replace("nDefaultPort = 18333;", "nDefaultPort = 19333;")
cp = cp.replace("base58Prefixes[PUBKEY_ADDRESS] = std::vector<unsigned char>(1,0);", "base58Prefixes[PUBKEY_ADDRESS] = std::vector<unsigned char>(1,40);")
cp = cp.replace("base58Prefixes[SECRET_KEY] =     std::vector<unsigned char>(1,128);", "base58Prefixes[SECRET_KEY] =     std::vector<unsigned char>(1,168);")
cp = cp.replace('bech32_hrp = "bc";', 'bech32_hrp = "hc";')
cp = cp.replace('bech32_hrp = "tb";', 'bech32_hrp = "thc";')
cp = cp.replace('vSeeds.emplace_back(', '// vSeeds.emplace_back(')
cp = cp.replace('vFixedSeeds = std::vector<uint8_t>(std::begin(chainparams_seed_main), std::end(chainparams_seed_main));', 'vFixedSeeds.clear();')
cp = cp.replace('vFixedSeeds = std::vector<uint8_t>(std::begin(chainparams_seed_test), std::end(chainparams_seed_test));', 'vFixedSeeds.clear();')

cp = cp.replace("CreateGenesisBlock(1231006505, 2083236893, 0x1d00ffff, 1, 50 * COIN)", f"CreateGenesisBlock({t_main}, {nonce_m}, {hex(bits)}, 1, 50 * COIN)")
cp = cp.replace("000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f", hash_m)
cp = cp.replace("4a5e1e4baab89f3a32518a88c31bc87f618f76673e2cc77ab2127b7afdeda33b", merkle_m)

cp = cp.replace("CreateGenesisBlock(1296688602, 414098458, 0x1d00ffff, 1, 50 * COIN)", f"CreateGenesisBlock({t_test}, {nonce_t}, {hex(bits)}, 1, 50 * COIN)")
cp = cp.replace("000000000933ea01ad0ee984209779baaec3ced90fa3f408719526f8d77f4943", hash_t)

cp = cp.replace("CreateGenesisBlock(1296688602, 2, 0x207fffff, 1, 50 * COIN)", f"CreateGenesisBlock({t_reg}, {nonce_r}, {hex(bits_reg)}, 1, 50 * COIN)")
cp = cp.replace("0f9188f13cb7b2c71f2a335e3a4fc328bf5beb436012afca590b1a11466e2206", hash_r)

assert hash_m in cp, "Mainnet Genesis Hash अपडेट नहीं हुआ!"
assert merkle_m in cp, "Mainnet Merkle Root अपडेट नहीं हुआ!"

cp = re.sub(r'checkpointData\s*=\s*\{.*?\n\s*\};', 'checkpointData = {};', cp, flags=re.DOTALL)
cp = re.sub(r'm_assumeutxo_data\s*=\s*\{.*?\n\s*\};', 'm_assumeutxo_data = {};', cp, flags=re.DOTALL)

with open(cp_path, "w") as f:
    f.write(cp)
print("Genesis Block सफलतापूर्वक अपडेट हो गया:", hash_m)
PY

echo "=== 7. RPC पोर्ट सेट हो रहे हैं ==="
sed -i 's/8332/9332/g; s/18332/19332/g; s/38332/39332/g; s/18443/19443/g' src/chainparamsbase.cpp

echo "=== 8. hcw-core कोड कंपाइल हो रहा है (15-45 मिनट लगेंगे) ==="
cmake -B build -DWITH_ZMQ=OFF -DBUILD_GUI=OFF -DBUILD_TESTS=OFF -DBUILD_BENCH=OFF
cmake --build build -j$(nproc)

echo "=== 9. बाइनरी इंस्टॉल हो रही हैं ==="
if [ -d "build/bin" ]; then
    sudo cp build/bin/bitcoind /usr/local/bin/hcwd
    sudo cp build/bin/bitcoin-cli /usr/local/bin/hcw-cli
    sudo cp build/bin/bitcoin-tx /usr/local/bin/hcw-tx
    sudo cp build/bin/bitcoin-wallet /usr/local/bin/hcw-wallet
else
    sudo cp build/src/bitcoind /usr/local/bin/hcwd
    sudo cp build/src/bitcoin-cli /usr/local/bin/hcw-cli
    sudo cp build/src/bitcoin-tx /usr/local/bin/hcw-tx
    sudo cp build/src/bitcoin-wallet /usr/local/bin/hcw-wallet
fi

echo "=== 10. फायरवॉल और कॉन्फ़िगरेशन ==="
sudo ufw allow 9333/tcp || true
mkdir -p ~/.bitcoin
RPC_PASS=$(openssl rand -hex 16)
cat << CONF > ~/.bitcoin/bitcoin.conf
server=1
rpcuser=hcwadmin
rpcpassword=${RPC_PASS}
rpcallowip=127.0.0.1
listen=1
port=9333
rpcport=9332
wallet=hcw_main
CONF

echo "=== 11. HCW नोड सर्विस सेटअप और पहला ब्लॉक माइनिंग ==="
CURRENT_USER=$(whoami)
CURRENT_HOME=$HOME

sudo bash -c "cat << SVC > /etc/systemd/system/hcwd.service
[Unit]
Description=Honest Chain World (hcw-core) Node Daemon
After=network.target

[Service]
Type=simple
User=${CURRENT_USER}
ExecStart=/usr/local/bin/hcwd -datadir=${CURRENT_HOME}/.bitcoin
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
SVC"

sudo systemctl daemon-reload
sudo systemctl enable hcwd
sudo systemctl start hcwd
sleep 8

hcw-cli createwallet "hcw_main"
MINER_ADDR=$(hcw-cli getnewaddress "" "legacy")
echo "आपका मुख्य माइनिंग एड्रेस: $MINER_ADDR"
hcw-cli generatetoaddress 1 "$MINER_ADDR"

echo "=== 12. वॉलेट बैकअप और स्थायी 24x7 ऑटो-माइनिंग सर्विस शुरू ==="
hcw-cli backupwallet "${CURRENT_HOME}/hcw_wallet_$(date +%s).dat"

sudo bash -c "cat << SVC > /etc/systemd/system/hcw-miner.service
[Unit]
Description=Honest Chain World (hcw-core) Auto Miner
After=hcwd.service
Requires=hcwd.service

[Service]
Type=simple
User=${CURRENT_USER}
  ExecStart=/bin/bash -c 'while true; do /usr/local/bin/hcw-cli generatetoaddress 1 "'"$MINER_ADDR"'" >/dev/null 2>&1; sleep 600; done'

Restart=always
RestartSec=10
[Install]
WantedBy=multi-user.target
SVC"
sudo systemctl daemon-reload
sudo systemctl enable hcw-miner
sudo systemctl start hcw-miner
echo "=== सेटअप पूरा हुआ! Honest Chain World (HCW) नोड और 24x7 ऑटो-माइनिंग चालू है ==="
EOF
chmod +x setup_hcw.sh
./setup_hcw.sh
