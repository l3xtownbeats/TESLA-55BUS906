#ifndef TESLA_MEMC_CPU_REFERENCE_H
#define TESLA_MEMC_CPU_REFERENCE_H

#include <cstdint>
#include <vector>

namespace tesla_memc {
struct Nv12View {
    const uint8_t* y;
    const uint8_t* uv;
    int width, height;
    int y_stride, uv_stride;
};

struct Nv12Buffer {
    std::vector<uint8_t> y, uv;
    int width, height, y_stride, uv_stride;
};

/* Experimental midpoint interpolator. Not real-time or TV-integrated. */
bool interpolate_midpoint_nv12(const Nv12View& first,
                               const Nv12View& second,
                               Nv12Buffer* out,
                               int block_size=8,
                               int search_radius=8);
} // namespace tesla_memc
#endif
