// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
#include "Cimbar.h"
#include "FrameReader.hpp"
#include "encoder/ReedSolomon.h"
#include "fountain/FountainDecoder.h"
#include "fountain/FountainMetadata.h"
#include <memory>
#include <string>
#define ZSTD_STATIC_LINKING_ONLY
#include "zstd/zstd.h"

using namespace cfc;

namespace {
int unpack(const Bytes& packed, std::string& name, Bytes& data) {
    if (ZSTD_isSkippableFrame(packed.data(), packed.size())) {
        char header[501]{};
        auto count = ZSTD_readSkippableFrame(header,sizeof(header),nullptr,packed.data(),packed.size());
        if (ZSTD_isError(count)) return -1;
        if (count > 1 && header[0]==1) name.assign(header+1, count-1);
    }
    std::unique_ptr<ZSTD_DCtx, decltype(&ZSTD_freeDCtx)> ctx(ZSTD_createDCtx(), ZSTD_freeDCtx);
    if (!ctx || ZSTD_isError(ZSTD_DCtx_setParameter(ctx.get(), ZSTD_d_windowLogMax, 26))) return -1;
    ZSTD_inBuffer src{packed.data(),packed.size(),0};
    Bytes buffer(ZSTD_DStreamOutSize());
    size_t remaining = 1;
    bool hasContentFrame = false;
    while (src.pos < src.size || remaining) {
        if (remaining==0 || src.pos==0)
            hasContentFrame |= !ZSTD_isSkippableFrame(packed.data()+src.pos, src.size-src.pos);
        ZSTD_outBuffer dst{buffer.data(),buffer.size(),0};
        auto before = src.pos;
        remaining = ZSTD_decompressStream(ctx.get(),&dst,&src);
        if (ZSTD_isError(remaining) || (src.pos==before && !dst.pos)) return -1;
        if (data.size()+dst.pos > CFCFileLimit) return -2;
        data.insert(data.end(),buffer.begin(),buffer.begin()+dst.pos);
    }
    return hasContentFrame ? 1 : -1;
}

// Never submit partial fountain packets. One lost RS word invalidates just
// the enclosing chunk, leaving the other chunks from this frame usable.
std::vector<Bytes> correct(const Bytes& coded, const Grid& g) {
    std::vector<Bytes> chunks;
    const unsigned rs = g.config.ecc_block_size;
    const unsigned message = rs - g.config.ecc_bytes;
    const unsigned span = rs * (g.chunk/message);
    ReedSolomon ecc(g.config.ecc_bytes);
    for (unsigned offset=0; offset+span<=coded.size(); offset+=span) {
        Bytes chunk(g.chunk);
        unsigned count = 0;
        for (unsigned i=0; i<span; i+=rs) {
            if (ecc.decode((const char*)coded.data()+offset+i, rs, (char*)chunk.data()+count) != message)
                break;
            count += message;
        }
        if (count == chunk.size()) chunks.push_back(std::move(chunk));
    }
    return chunks;
}
}

struct CFCReceiver {
    FrameReader reader;
    std::unique_ptr<FountainDecoder> decoder;
    int mode = 0;
    uint32_t previous, active = 0;
    std::string name;
    Bytes restored;

    explicit CFCReceiver(uint32_t previousID) : previous(previousID) {}

    CFCResult receive(Frame image) {
        CFCResult result{};
        result.mode = mode;
        if (!reader.locate(image)) return result;
        for (int candidate : {4,66,67,68}) {
            if (mode && mode != candidate) continue;
            const Grid& g = grid(candidate);
            auto coded = reader.read(g);
            if (coded.empty()) continue;
            for (auto& bytes : correct(coded,g)) {
                FountainMetadata meta((const char*)bytes.data(),g.chunk);
                unsigned length = meta.file_size();
                if (length <= unsigned(g.payload) || meta.id()==previous) continue;
                unsigned needed = (length+g.payload-1)/g.payload;
                if (needed > 64000) continue;
                if (!decoder || active != meta.id()) {
                    decoder = std::make_unique<FountainDecoder>(length,g.payload);
                    if (!decoder->good()) {
                        decoder.reset();
                        continue;
                    }
                    active = meta.id();
                }
                mode = result.mode = candidate;
                result.transferID = active;
                result.totalBytes = length;
                if (!decoder->decode(meta.block_id(),bytes.data()+6,g.payload)) {
                    result.receivedBytes = std::min(result.totalBytes, decoder->progress() * g.payload);
                    continue;
                }

                auto packed = decoder->recover();
                decoder.reset();
                restored.clear();
                name.clear();
                result.state = packed ? unpack(*packed,name,restored) : -1;
                previous = active;
                if (result.state == 1) {
                    result.receivedBytes = length;
                    result.data = restored.data();
                    result.length = restored.size();
                    result.name = name.c_str();
                }
                return result;
            }
            if (mode) break;
        }
        return result;
    }
};

CFCReceiver *cfc_receiver_create(uint32_t previousID) {
    try { return new CFCReceiver(previousID); } catch (...) { return nullptr; }
}
void cfc_receiver_destroy(CFCReceiver *receiver) { delete receiver; }

void cfc_receiver_set_mode(CFCReceiver *receiver, int mode) {
    if (!receiver || (mode && !validMode(mode))) return;
    receiver->mode = mode;
    receiver->decoder.reset();
}

CFCResult cfc_receive(CFCReceiver *receiver, const uint8_t *bgra, int width, int height, int stride) {
    if (!receiver) return {};
    try { return receiver->receive({bgra,width,height,stride}); }
    catch (...) {
        receiver->decoder.reset();
        CFCResult failure{};
        failure.state = -1;
        return failure;
    }
}
