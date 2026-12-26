#include <iostream>
#include <vector>
#include <string>
#include <ctime>
#include <sstream>
#include <iomanip>
#include <cstring>
#include <cstdint>
#include <thread>
#include <mutex>

// नेटवर्क सॉकेट हेडर (Linux/macOS और Windows दोनों के लिए)
#ifdef _WIN32
    #include <winsock2.h>
    #include <ws2tcpip.h>
    #pragma comment(lib, "ws2_32.lib")
#else
    #include <sys/socket.h>
    #include <netinet/in.h>
    #include <arpa/inet.h>
    #include <unistd.h>
#endif

// ==========================================
// 1. असली SHA-256 क्रिप्टोग्राफिक हैशिंग
// ==========================================
class SHA256 {
private:
    uint32_t state[8];
    uint64_t bitlen;
    uint8_t data[64];
    uint32_t datalen;

    static constexpr uint32_t k[64] = {
        0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
        0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
        0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
        0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
        0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
        0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
        0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
        0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2
    };

    static uint32_t rotr(uint32_t x, uint32_t n) { return (x >> n) | (x << (32 - n)); }

    void transform() {
        uint32_t a, b, c, d, e, f, g, h, i, j, t1, t2, m[64];
        for (i = 0, j = 0; i < 16; ++i, j += 4)
            m[i] = (data[j] << 24) | (data[j + 1] << 16) | (data[j + 2] << 8) | (data[j + 3]);
        for (; i < 64; ++i)
            m[i] = (((m[i - 2] >> 17) | (m[i - 2] << 15)) ^ ((m[i - 2] >> 19) | (m[i - 2] << 13)) ^ (m[i - 2] >> 10))
                 + m[i - 7]
                 + (((m[i - 15] >> 7) | (m[i - 15] << 25)) ^ ((m[i - 15] >> 18) | (m[i - 15] << 14)) ^ (m[i - 15] >> 3))
                 + m[i - 16];

        a = state[0]; b = state[1]; c = state[2]; d = state[3];
        e = state[4]; f = state[5]; g = state[6]; h = state[7];

        for (i = 0; i < 64; ++i) {
            t1 = h + (rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)) + ((e & f) ^ (~e & g)) + k[i] + m[i];
            t2 = (rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
            h = g; g = f; f = e; e = d + t1;
            d = c; c = b; b = a; a = t1 + t2;
        }
        state[0] += a; state[1] += b; state[2] += c; state[3] += d;
        state[4] += e; state[5] += f; state[6] += g; state[7] += h;
    }

public:
    SHA256() {
        datalen = 0; bitlen = 0;
        state[0] = 0x6a09e667; state[1] = 0xbb67ae85; state[2] = 0x3c6ef372; state[3] = 0xa54ff53a;
        state[4] = 0x510e527f; state[5] = 0x9b05688c; state[6] = 0x1f83d9ab; state[7] = 0x5be0cd19;
    }

    void update(const uint8_t* in, size_t len) {
        for (size_t i = 0; i < len; ++i) {
            data[datalen] = in[i];
            datalen++;
            if (datalen == 64) { transform(); bitlen += 512; datalen = 0; }
        }
    }

    std::string final() {
        uint32_t i = datalen;
        if (datalen < 56) {
            data[i++] = 0x80;
            while (i < 56) data[i++] = 0x00;
        } else {
            data[i++] = 0x80;
            while (i < 64) data[i++] = 0x00;
            transform();
            memset(data, 0, 56);
        }
        bitlen += datalen * 8;
        for (int j = 0; j < 8; ++j) data[63 - j] = (bitlen >> (j * 8)) & 0xff;
        transform();

        std::ostringstream oss;
        for (i = 0; i < 8; ++i)
            oss << std::hex << std::setw(8) << std::setfill('0') << state[i];
        return oss.str();
    }

    static std::string hash(const std::string& input) {
        SHA256 sha;
        sha.update(reinterpret_cast<const uint8_t*>(input.c_str()), input.size());
        return sha.final();
    }
};

// ==========================================
// 2. लेन-देन (Transaction) और उसका सत्यापन
// ==========================================
struct Transaction {
    std::string sender;
    std::string receiver;
    double amount;
    std::string signature;

    // लेन-देन का डिजिटल हस्ताक्षर (Signature) बनाना
    void signTransaction(const std::string& secretKey) {
        signature = SHA256::hash(sender + receiver + std::to_string(amount) + secretKey);
    }

    // लेन-देन की वैधता जाँचने का नियम
    bool isValid() const {
        if (sender == "COINBASE") return true; // माइनिंग इनाम हमेशा वैध
        if (sender.empty() || receiver.empty() || amount <= 0) return false;
        if (signature.length() != 64) return false; // वैध SHA-256 हस्ताक्षर आवश्यक
        return true;
    }

    std::string toString() const {
        std::ostringstream oss;
        oss << sender << "->" << receiver << ":" << amount << " HCW [Sig:" << signature.substr(0, 8) << "...]";
        return oss.str();
    }
};

// ==========================================
// 3. ब्लॉक संरचना (Block Structure)
// ==========================================
struct Block {
    int index;
    std::string timestamp;
    std::vector<Transaction> transactions;
    std::string previousHash;
    std::string hash;
    int nonce;

    Block(int idx, const std::vector<Transaction>& txs, const std::string& prevHash, int difficulty = 3)
        : index(idx), transactions(txs), previousHash(prevHash), nonce(0) {
        timestamp = getCurrentTimestamp();
        hash = mineBlock(difficulty);
    }

    static std::string getCurrentTimestamp() {
        std::time_t now = std::time(nullptr);
        char buf[64];
        std::strftime(buf, sizeof(buf), "%Y-%m-%d %H:%M:%S", std::localtime(&now));
        return std::string(buf);
    }

    std::string calculateHash() const {
        std::ostringstream oss;
        oss << index << timestamp << previousHash << nonce;
        for (const auto& tx : transactions) oss << tx.toString();
        return SHA256::hash(oss.str());
    }

    std::string mineBlock(int difficulty) {
        std::string target(difficulty, '0');
        std::string currentHash = calculateHash();
        while (currentHash.substr(0, difficulty) != target) {
            nonce++;
            currentHash = calculateHash();
        }
        return currentHash;
    }
};

// ==========================================
// 4. HCW नोड और TCP/P2P नेटवर्किंग
// ==========================================
class HonestChainWorldNode {
private:
    std::vector<Block> chain;
    std::mutex chainMutex;
    int port;

    void handleClient(int clientSocket) {
        char buffer[1024] = {0};
        int bytesRead = recv(clientSocket, buffer, sizeof(buffer) - 1, 0);
        if (bytesRead > 0) {
            std::string msg(buffer);
            std::cout << "\n[P2P नेटवर्क संदेश प्राप्त]: " << msg << "\n";
            std::string reply = "HCW_ACK: चेन की ऊंचाई = " + std::to_string(chain.size());
            send(clientSocket, reply.c_str(), reply.size(), 0);
        }
#ifdef _WIN32
        closesocket(clientSocket);
#else
        close(clientSocket);
#endif
    }

public:
    HonestChainWorldNode(int listenPort) : port(listenPort) {
        Transaction genesisTx{"COINBASE", "Chensukh_Founder", 1000.0, "GENESIS_SIG"};
        chain.emplace_back(0, std::vector<Transaction>{genesisTx}, "00000000000000000000000000000000", 2);
    }

    // ब्लॉक जोड़ने से पहले सभी लेन-देन का सत्यापन
    bool addBlock(const std::vector<Transaction>& txs) {
        for (const auto& tx : txs) {
            if (!tx.isValid()) {
                std::cout << "[त्रुटि] अमान्य लेन-देन अस्वीकार किया गया!\n";
                return false;
            }
        }
        std::lock_guard<std::mutex> lock(chainMutex);
        const Block& prev = chain.back();
        chain.emplace_back(prev.index + 1, txs, prev.hash, 3);
        return true;
    }

    // पूरी ब्लॉकचेन की अखंडता (Integrity) की जाँच
    bool isChainValid() const {
        for (size_t i = 1; i < chain.size(); ++i) {
            const Block& curr = chain[i];
            const Block& prev = chain[i - 1];
            if (curr.hash != curr.calculateHash()) return false;
            if (curr.previousHash != prev.hash) return false;
        }
        return true;
    }

    // TCP सर्वर शुरू करना ताकि दूसरे नोड्स जुड़ सकें
    void startP2PServer() {
        std::thread([this]() {
            int serverFd = socket(AF_INET, SOCK_STREAM, 0);
            sockaddr_in address{};
            address.sin_family = AF_INET;
            address.sin_addr.s_addr = INADDR_ANY;
            address.sin_port = htons(port);

            if (bind(serverFd, (struct sockaddr*)&address, sizeof(address)) < 0) {
                std::cout << "[चेतावनी] पोर्ट " << port << " व्यस्त है।\n";
                return;
            }
            listen(serverFd, 5);
            std::cout << "[P2P सर्वर सक्रिय] पोर्ट " << port << " पर अन्य HCW नोड्स की प्रतीक्षा जारी...\n";

            while (true) {
                int clientSocket = accept(serverFd, nullptr, nullptr);
                if (clientSocket >= 0) {
                    std::thread(&HonestChainWorldNode::handleClient, this, clientSocket).detach();
                }
            }
        }).detach();
    }

    // किसी अन्य HCW नोड से जुड़ना
    void connectToPeer(const std::string& ip, int peerPort) {
        int sock = socket(AF_INET, SOCK_STREAM, 0);
        sockaddr_in peerAddr{};
        peerAddr.sin_family = AF_INET;
        peerAddr.sin_port = htons(peerPort);
        inet_pton(AF_INET, ip.c_str(), &peerAddr.sin_addr);

        if (connect(sock, (struct sockaddr*)&peerAddr, sizeof(peerAddr)) == 0) {
            std::string hello = "HELLO_HCW_NODE (Latest Hash: " + chain.back().hash.substr(0, 12) + ")";
            send(sock, hello.c_str(), hello.size(), 0);
            char buffer[1024] = {0};
            recv(sock, buffer, sizeof(buffer) - 1, 0);
            std::cout << "[Peer उत्तर]: " << buffer << "\n";
        } else {
            std::cout << "[जानकारी] " << ip << ":" << peerPort << " पर कोई अन्य नोड नहीं मिला।\n";
        }
#ifdef _WIN32
        closesocket(sock);
#else
        close(sock);
#endif
    }

    void printChain() {
        std::lock_guard<std::mutex> lock(chainMutex);
        std::cout << "\n================ Honest Chain World (HCW) ================\n";
        for (const auto& b : chain) {
            std::cout << "ब्लॉक #" << b.index << " | समय: " << b.timestamp << " | Nonce: " << b.nonce << "\n"
                      << "  पिछला हैश : " << b.previousHash << "\n"
                      << "  वर्तमान हैश: " << b.hash << "\n"
                      << "  लेन-देन   :\n";
            for (const auto& tx : b.transactions) {
                std::cout << "    - " << tx.toString() << "\n";
            }
        }
        std::cout << "चेन की वैधता (Valid): " << (isChainValid() ? "हाँ (सुरक्षित)" : "नहीं (छेड़छाड़ हुई है)") << "\n";
        std::cout << "==========================================================\n";
    }
};

int main() {
#ifdef _WIN32
    WSADATA wsaData;
    WSAStartup(MAKEWORD(2, 2), &wsaData);
#endif

    // पोर्ट 8333 पर HCW नोड शुरू करें
    HonestChainWorldNode hcwNode(8333);
    hcwNode.startP2PServer();

    // एक वैध लेन-देन बनाएं और उस पर हस्ताक्षर करें
    Transaction tx1{"Chensukh_Founder", "Rahul_Wallet", 150.0, ""};
    tx1.signTransaction("MY_PRIVATE_KEY_123");

    std::cout << "ब्लॉक #1 माइन किया जा रहा है...\n";
    hcwNode.addBlock({tx1});

    // पूरी ब्लॉकचेन प्रिंट करें
    hcwNode.printChain();

    // दूसरे नोड से जुड़ने का प्रयास (उदाहरण के लिए पोर्ट 8334 पर)
    hcwNode.connectToPeer("127.0.0.1", 8334);

#ifdef _WIN32
    WSACleanup();
#endif
    return 0;
}
