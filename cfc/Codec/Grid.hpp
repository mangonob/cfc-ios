// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
// Grid and symbol definitions adapted from libcimbar in cfc 0.6.8.
#pragma once
#include <array>
#include <algorithm>
#include <cstdint>
#include "cimb_translator/Config.h"
#include "cimb_translator/CellPositions.h"

namespace cfc {
using Bytes = std::vector<uint8_t>;

// bitmap/4/00.png … 0f.png, top-left pixel in bit zero.
constexpr uint64_t symbols[16] = {
    0x0103070f1f3f7fffULL,
    0xff7f3f1f0f070301ULL,
    0x80c0e0f0f8fcfeffULL,
    0xfffefcf8f0e0c080ULL,
    0x181818ffff181818ULL,
    0x66e7e70000e7e766ULL,
    0x3c7ee7c3c3e77e3cULL,
    0xffff7e7e3c3c1818ULL,
    0x030f3fffff3f0f03ULL,
    0xff3f0f00000f3fffULL,
    0xfffcf00000f0fcffULL,
    0x8181c3c3e7e7e7e7ULL,
    0xe7e7e7e7c3c38181ULL,
    0x00183c7ee7c30000ULL,
    0x30381c0e0e1c3830ULL,
    0x1e1e38381c1c7878ULL,
};

inline bool validMode(int mode) {
    return mode == 4 || mode == 66 || mode == 67 || mode == 68;
}

struct Grid {
    const int mode;
    const cimbar::conf config;
    const int width, height, chunk, payload, blocks;
    const CellPositions::positions_list cells;

    explicit Grid(int value)
        : mode(value), config(cimbar::Config::temp_conf(mode)),
          width(config.image_size_x), height(config.image_size_y),
          chunk(config.fountain_chunk_size()), payload(chunk - 6),
          blocks(config.fountain_chunks_per_frame()),
          cells(CellPositions::compute({9, 9}, {config.cells_per_col_x, config.cells_per_col_y},
                config.cell_offset, {config.corner_padding_x(), config.corner_padding_y()},
                config.ecc_block_size, 2)) {}

    // Modern codes put the symbol and color planes in separate RS blocks.
    // 4C couples each pair into a single 6-bit value.
    std::pair<unsigned, unsigned> offsets(unsigned i) const {
        if (mode == 4) return {6*i+2, 6*i};
        return {4*i, unsigned(4*cells.size()) + 2*i};
    }
};

inline const Grid& grid(int mode) {
    static const Grid legacy(4), micro(66), mini(67), regular(68);
    switch (mode) {
        case 4: return legacy;
        case 66: return micro;
        case 67: return mini;
        default: return regular;
    }
}

inline unsigned bits(const Bytes& bytes, unsigned pos, unsigned n) {
    if (pos % 8 + n > 8) {
        // Every fourth legacy cell splits its symbol across two bytes.
        return ((bytes[pos/8] & 3) << 2) | (bytes[pos/8+1] >> 6);
    }
    return (bytes[pos / 8] >> (8 - n - pos % 8)) & ((1U << n) - 1);
}

inline void put(Bytes& bytes, unsigned pos, unsigned n, unsigned value) {
    if (pos % 8 + n > 8) {
        bytes[pos/8] |= value >> 2;
        bytes[pos/8+1] |= value << 6;
        return;
    }
    bytes[pos / 8] |= value << (8 - n - pos % 8);
}
}
