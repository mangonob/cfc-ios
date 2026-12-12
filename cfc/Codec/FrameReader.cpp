// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
#include "FrameReader.hpp"
#include "extractor/Scanner.h"
#include <cmath>

namespace cfc {
namespace {
struct Pixel {
    uint8_t b, g, r, intensity;
};

int threshold(const std::array<int,256>& counts, int total) {
    double sum = 0, lowSum = 0, best = 0;
    int low = 0, result = 128;
    for (int i=0; i<256; ++i) sum += double(i)*counts[i];
    for (int i=0; i<255; ++i) {
        low += counts[i];
        if (!low || low == total) continue;
        lowSum += double(i)*counts[i];
        double delta = lowSum*total - sum*low;
        double score = delta*delta / (double(low)*(total-low));
        if (score > best) {
            best = score;
            result = i;
        }
    }
    return std::max(result, 24);
}

Pixel sample(Frame image, float x, float y) {
    if (!(x >= 0 && y >= 0 && x < image.width-1 && y < image.height-1)) return {};
    int ix = int(x), iy = int(y);
    const uint8_t *p = image.data + iy*image.stride + ix*4;
    int a = int((x-ix)*256), b = int((y-iy)*256);
    auto mix = [&](int c) -> uint8_t {
        int top = p[c]*(256-a) + p[c+4]*a;
        int bottom = p[c+image.stride]*(256-a) + p[c+4+image.stride]*a;
        return (top*(256-b) + bottom*b) >> 16;
    };
    uint8_t blue=mix(0), green=mix(1), red=mix(2);
    return {blue,green,red,uint8_t((red + green*2 + blue)/4)};
}

// Lens distortion bends the grid between the anchors. Estimate local drift
// from the dark, one-pixel gutters repeated every nine pixels.
int gutter(const Pixel *center, int stride, int across) {
    int best = 0, minimum = INT_MAX;
    for (int shift=-4; shift<=4; ++shift) {
        int sum = 0;
        for (int gap=-14; gap<=13; gap+=9) {
            const Pixel *p = center+(gap+shift)*stride;
            for (int j=-14; j<=14; j+=2) sum += p[j*across].intensity;
        }
        if (sum < minimum) { minimum = sum; best = shift; }
    }
    return best;
}

struct Cell {
    unsigned symbol = 0, color = 0;
    int distance = 65;
};

// Try nearby sample windows when the perspective fit misses by a pixel.
Cell readCell(const Pixel *base, int pitch) {
    Cell best;
    for (int offset : {0, -1, 1, -pitch, pitch, -pitch-1, -pitch+1, pitch-1, pitch+1}) {
        const Pixel *p = base+offset;
        int total = 0;
        for (int y=0; y<8; ++y)
            for (int x=0; x<8; ++x) total += p[y*pitch+x].intensity;
        uint64_t mask = 0;
        int r=0,g=0,b=0;
        for (int y=0; y<8; ++y) {
            for (int x=0; x<8; ++x) {
                const Pixel& px = p[y*pitch+x];
                if (px.intensity*64 > total) {
                    mask |= uint64_t(1) << (y*8+x);
                    r += px.r;
                    g += px.g;
                    b += px.b;
                }
            }
        }
        for (unsigned k=0; k<16; ++k) {
            int distance = __builtin_popcountll(mask ^ symbols[k]);
            if (distance < best.distance) {
                unsigned color = std::max(r,b)*2 < g ? 0 : (r <= b && r <= g ? 1 : (b < g ? 2 : 3));
                best = {k,color,distance};
            }
        }
        if (best.distance <= 3) break;
    }
    return best;
}
}

bool FrameReader::locate(Frame input) {
    image = input;
    if (!input.data || input.width < 180 || input.height < 180 ||
        input.width > 4096 || input.height > 4096 ||
        input.stride < 4*input.width || input.stride > 65536) return false;
    gray.resize(input.width * input.height);
    std::array<int,256> histogram{};
    for (int y=0; y<input.height; ++y) {
        auto *row = input.data+y*input.stride;
        for (int x=0; x<input.width; ++x) {
            uint8_t luma = (row[4*x] + 2*row[4*x+1] + row[4*x+2]) >> 2;
            gray[y*input.width+x] = luma;
            if ((x & 3)==0) ++histogram[luma];
        }
    }
    const int level = threshold(histogram, ((input.width+3)/4)*input.height);
    for (auto& p : gray) p = p > level;
    Scanner scanner({gray.data(),input.width,input.height});
    auto anchors = scanner.scan();
    if (anchors.size()!=4) return false;
    for (int i=0; i<4; ++i) {
        auto& a = anchors[i];
        corners[i] = {(a.x()+a.xmax()+1)*0.5, (a.y()+a.ymax()+1)*0.5};
    }
    return true;
}

Bytes FrameReader::read(const Grid& grid) {
    // Map the unit square of anchor centers onto the camera quadrilateral.
    const auto& [p,q,r,s] = corners;
    double dx=q.x-s.x, dy=q.y-s.y, ex=r.x-s.x, ey=r.y-s.y;
    double ax=p.x-q.x+s.x-r.x, ay=p.y-q.y+s.y-r.y;
    double det = dx*ey - dy*ex;
    if (std::abs(det) < 10000) return {};
    double g = (ax*ey - ay*ex)/det, h = (dx*ay - dy*ax)/det;
    if (std::abs(g)+std::abs(h) > 0.85) return {};
    double ratio = std::hypot(q.x-p.x,q.y-p.y) / std::max(1.,std::hypot(r.x-p.x,r.y-p.y));
    if (std::abs(ratio*(grid.height-60)/(grid.width-60)-1) > .38) return {};
    double X = q.x*(1+g)-p.x, Y = q.y*(1+g)-p.y;
    double U = r.x*(1+h)-p.x, V = r.y*(1+h)-p.y;
    std::vector<Pixel> plane(grid.width*grid.height);
    for (int y=0; y<grid.height; ++y) {
        double v = (y+0.5-30)/(grid.height-60);
        for (int x=0; x<grid.width; ++x) {
            double u = (x+0.5-30)/(grid.width-60);
            double w = 1/(g*u+h*v+1);
            plane[y*grid.width+x] = sample(image,(p.x+X*u+U*v)*w-.5,(p.y+Y*u+V*v)*w-.5);
        }
    }

    Bytes bytes(grid.config.capacity());
    int quality = 0;
    for (unsigned i=0; i<grid.cells.size(); ++i) {
        auto [x,y] = grid.cells[i];
        // Move the search area by whole cell pitches near the image edges.
        auto centerCoordinate = [](int origin, int length) {
            if (origin < 26) return origin + 4 + 18;
            if (origin > length-28) return origin + 4 - 18;
            return origin + 4;
        };
        int cx = centerCoordinate(x,grid.width), cy = centerCoordinate(y,grid.height);
        const Pixel *center = &plane[cy*grid.width+cx];
        x += gutter(center,1,grid.width);
        y += gutter(center,grid.width,1);
        Cell cell = readCell(&plane[y*grid.width+x], grid.width);
        quality += cell.distance;
        if (i==127 && quality > 128*11) return {};
        auto [symbol, color] = grid.offsets(i);
        put(bytes,symbol,4,cell.symbol);
        put(bytes,color,2,(cell.color + (grid.mode==4 ? 3 : 0)) % 4);
    }
    return bytes;
}
}
