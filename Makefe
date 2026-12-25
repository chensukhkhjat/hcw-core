# Makefile for Honest Chain World (HCW) Core Node
CXX = g++
CXXFLAGS = -O3 -std=c++17 -Wall
LDFLAGS = -lssl -lcrypto

TARGET = hcw_node
SRC = hcw_node.cpp

all: $(TARGET)

$(TARGET): $(SRC)
	$(CXX) $(CXXFLAGS) $(SRC) -o $(TARGET) $(LDFLAGS)
	@echo "=== Honest Chain World (hcw_node) compiled successfully! ==="

clean:
	rm -f $(TARGET)
	@echo "=== Cleaned build binaries ==="

.PHONY: all clean
