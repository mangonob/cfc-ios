// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
// Adapted from libcimbar Encoder, CimbWriter and fountain_encoder_stream.
#include "Cimbar.h"
#include "Grid.hpp"
#include "encoder/ReedSolomon.h"
#include "fountain/FountainEncoder.h"
#include "fountain/FountainMetadata.h"
#include <memory>
#include <cstring>
#define ZSTD_STATIC_LINKING_ONLY
#include "zstd/zstd.h"

using namespace cfc;

namespace {
constexpr uint32_t palette[] = {0xff00ff00, 0xff00ffff, 0xffffff00, 0xffff00ff};

void drawAnchors(uint32_t *pixels, int width, int height) {
    constexpr uint32_t white = 0xffffffff;
    std::fill_n(pixels, width * height, 0xff000000);
    for (int j = 0; j < 4; ++j) {
        int left = (j & 1) ? width - 60 : 0;
        int top = (j & 2) ? height - 60 : 0;
        for (int y = 2; y < 58; ++y) {
            for (int x = 2; x < 58; ++x) {
                int edge = std::min({x, y, 59-x, 59-y});
                if (edge < 9 || edge >= (j == 3 ? 23 : 16))
                    pixels[(top+y)*width + left+x] = white;
            }
        }
    }
    for (int i = 0; i < 2; ++i) {
        std::fill_n(pixels + (2+i)*width + width/2-50, 100, white);
        std::fill_n(pixels + (height-4+i)*width + width/2-150, 300, white);
        for (int y = height/2-50; y < height/2+50; ++y)
            pixels[y*width + 2+i] = pixels[y*width + width-4+i] = white;
    }
}

Bytes compress(const uint8_t *input, size_t size, const char *name, int chunk) {
    std::string header(1, '\1');
    header += name;
    if (header.size() > 500 || size > CFCFileLimit) return {};
    Bytes bytes(header.size() + 8 + ZSTD_compressBound(size));
    size_t offset = ZSTD_writeSkippableFrame(bytes.data(), bytes.size(), header.data(), header.size(), 0);
    if (ZSTD_isError(offset)) return {};
    size_t length = ZSTD_compress(bytes.data()+offset, bytes.size()-offset, input, size, 5);
    if (ZSTD_isError(length) || length+offset >= (1U<<25)) return {};
    bytes.resize(offset + length);
    if (bytes.size() < size_t(chunk)) {
        // Wirehair needs more than one source block.
        size_t padding = std::max<size_t>(9, size_t(chunk)+1-bytes.size());
        Bytes zeroes(padding-8);
        offset = bytes.size();
        bytes.resize(offset+padding);
        if (ZSTD_writeSkippableFrame(bytes.data()+offset, padding, zeroes.data(), zeroes.size(), 0) != padding)
            return {};
    }
    return bytes;
}
}

struct CFCTransmitter {
    const Grid& g;
    const Bytes data;
    const uint8_t stream;
    FountainEncoder encoder;
    ReedSolomon ecc;
    unsigned next = 0;

    CFCTransmitter(const Grid& grid, Bytes bytes, uint8_t id)
        : g(grid), data(std::move(bytes)), stream(id & 127),
          encoder(data.data(), data.size(), g.payload), ecc(g.config.ecc_bytes) {}

    bool render(uint32_t *pixels) {
        Bytes chunks(g.chunk*g.blocks);
        for (int i=0; i<g.blocks; ++i) {
            auto *ptr = chunks.data() + i*g.chunk;
            if (next >= std::min<size_t>(65536, 8*(data.size()/g.payload+1))) next = 0;
            if (encoder.encode(next, ptr+6, g.payload) != size_t(g.payload)) {
                ++next; // skip the short final systematic packet
                if (encoder.encode(next, ptr+6, g.payload) != size_t(g.payload)) return false;
            }
            FountainMetadata::to_uint8_arr(stream, unsigned(data.size()), uint16_t(next++), ptr);
        }
        Bytes coded(g.config.capacity());
        unsigned length = g.config.ecc_block_size - g.config.ecc_bytes;
        for (unsigned src=0, dst=0; src<chunks.size(); src+=length, dst+=g.config.ecc_block_size) {
            if (ecc.encode((char*)chunks.data()+src, length, (char*)coded.data()+dst) <= 0) return false;
        }

        drawAnchors(pixels, g.width, g.height);
        for (unsigned i=0; i<g.cells.size(); ++i) {
            auto [sx, cx] = g.offsets(i);
            uint64_t mask = symbols[bits(coded,sx,4)];
            auto color = palette[(bits(coded,cx,2) + (g.mode==4 ? 1 : 0)) % 4];
            auto [x,y] = g.cells[i];
            for (int row=0; row<8; ++row) {
                auto *dst = pixels + (y+row)*g.width + x;
                for (int col=0; col<8; ++col, mask>>=1)
                    if (mask & 1) dst[col] = color;
            }
        }
        return true;
    }
};

CFCTransmitter *cfc_transmitter_create(const uint8_t *bytes, size_t length, const char *name,
                                      int mode, uint8_t streamID) {
    if ((!bytes && length) || !name || !validMode(mode)) return nullptr;
    try {
        const Grid& g = grid(mode);
        auto data = compress(bytes, length, name, g.chunk);
        if (data.empty()) return nullptr;
        auto tx = std::make_unique<CFCTransmitter>(g, std::move(data), streamID);
        return tx->encoder.good() ? tx.release() : nullptr;
    } catch (...) { return nullptr; }
}

int cfc_width(const CFCTransmitter *tx) { return tx->g.width; }
int cfc_height(const CFCTransmitter *tx) { return tx->g.height; }
void cfc_transmitter_destroy(CFCTransmitter *tx) { delete tx; }

int cfc_render(CFCTransmitter *tx, uint32_t *pixels, size_t count) {
    if (!tx || !pixels || count < size_t(tx->g.width * tx->g.height)) return 0;
    try { return tx->render(pixels); } catch (...) { return 0; }
}
