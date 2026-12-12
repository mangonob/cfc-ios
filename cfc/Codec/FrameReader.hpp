#pragma once
#include "Grid.hpp"

namespace cfc {
// A borrowed BGRA plane, including any per-row alignment bytes from AVFoundation.
struct Frame {
    const uint8_t *data;
    int width, height, stride;
};

class FrameReader {
public:
    bool locate(Frame input);
    Bytes read(const Grid& grid);
private:
    struct Corner { double x, y; };
    Frame image{};
    Corner corners[4]{};
    Bytes gray;
};
}
