/*
 * CPU reference frame interpolator (NV12, 8-bit luma/chroma).
 * Experimental offline/reference implementation only:
 * - exhaustive integer block matching on Y plane;
 * - bidirectional motion search;
 * - midpoint synthesis by forward splatting with hole fallback.
 *
 * Not a production MEMC engine: no sub-pixel refinement, occlusion model,
 * scene-cut detector, HDR/P010 path, GPU acceleration, fences or real-time
 * guarantees. Do not wire into SurfaceFlinger/HDMI on MT9602 without profiling.
 */
#include "memc_cpu_reference.h"

#include <algorithm>
#include <cstddef>
#include <limits>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <vector>

namespace tesla_memc {

struct Motion { int dx, dy; };

static inline int sad_block(const Nv12View& a, const Nv12View& b,
                            int x, int y, int dx, int dy, int block) {
    int sum = 0;
    for (int j=0; j<block; ++j) {
        const uint8_t* pa = a.y + (y+j)*a.y_stride + x;
        const uint8_t* pb = b.y + (y+j+dy)*b.y_stride + x+dx;
        for (int i=0; i<block; ++i) sum += std::abs(int(pa[i])-int(pb[i]));
    }
    return sum;
}

static Motion search(const Nv12View& a, const Nv12View& b,
                     int x, int y, int block, int radius) {
    Motion best{0,0};
    int best_cost = 0x7fffffff;
    const int max_dx = std::min(radius, b.width - x - block);
    const int min_dx = std::max(-radius, -x);
    const int max_dy = std::min(radius, b.height - y - block);
    const int min_dy = std::max(-radius, -y);
    for (int dy=min_dy; dy<=max_dy; ++dy) {
        for (int dx=min_dx; dx<=max_dx; ++dx) {
            const int cost = sad_block(a,b,x,y,dx,dy,block);
            if (cost < best_cost) { best_cost=cost; best={dx,dy}; }
        }
    }
    return best;
}

static int scale_motion(int value, uint32_t numerator, uint32_t denominator) {
    const int64_t magnitude = value < 0 ? -int64_t(value) : int64_t(value);
    const int64_t scaled = (magnitude * numerator + denominator/2) / denominator;
    return value < 0 ? -int(scaled) : int(scaled);
}

bool interpolate_at_nv12(const Nv12View& first,
                         const Nv12View& second,
                         Nv12Buffer* out,
                         uint32_t time_num,
                         uint32_t time_den,
                         int block_size,
                         int search_radius) {
    if (!out || !first.y || !second.y || !first.uv || !second.uv ||
        first.width != second.width || first.height != second.height ||
        first.width <= 0 || first.height <= 0 ||
        time_den == 0 || time_num == 0 || time_num >= time_den ||
        (first.width & 1) || (first.height & 1) ||
        first.y_stride < first.width || second.y_stride < second.width ||
        first.uv_stride < first.width || second.uv_stride < second.width ||
        size_t(first.width) > std::numeric_limits<size_t>::max()/size_t(first.height) ||
        block_size < 4 || block_size > 32 ||
        search_radius < 0 || search_radius > 32) return false;

    const int w=first.width, h=first.height;
    out->width=w; out->height=h; out->y_stride=w; out->uv_stride=w;
    out->y.assign(size_t(w)*h, 0);
    out->uv.resize(size_t(w)*(h/2));

    std::vector<Motion> fwd, bwd;
    const int cols=(w+block_size-1)/block_size;
    const int rows=(h+block_size-1)/block_size;
    fwd.reserve(size_t(cols)*rows); bwd.reserve(size_t(cols)*rows);
    for (int by=0; by<h; by+=block_size) {
        for (int bx=0; bx<w; bx+=block_size) {
            const int bw=std::min(block_size,w-bx);
            const int bh=std::min(block_size,h-by);
            // Search only full blocks; partial edges use zero motion.
            if (bw!=block_size || bh!=block_size) {
                fwd.push_back({0,0}); bwd.push_back({0,0}); continue;
            }
            fwd.push_back(search(first,second,bx,by,block_size,search_radius));
            bwd.push_back(search(second,first,bx,by,block_size,search_radius));
        }
    }

    // Bidirectional midpoint warp. Each source contributes at half weight.
    std::vector<uint16_t> accum(size_t(w)*h,0);
    std::vector<uint8_t> weight(size_t(w)*h,0);
    size_t k=0;
    for (int by=0; by<h; by+=block_size) for (int bx=0; bx<w; bx+=block_size,++k) {
        const Motion m=fwd[k];
        const int fdx=scale_motion(m.dx,time_num,time_den);
        const int fdy=scale_motion(m.dy,time_num,time_den);
        for (int j=0;j<block_size && by+j<h;++j)
            for (int i=0;i<block_size && bx+i<w;++i) {
                const int sx=bx+i, sy=by+j;
                const int tx=sx + fdx;
                const int ty=sy + fdy;
                if (tx>=0 && tx<w && ty>=0 && ty<h) {
                    const size_t p=size_t(ty)*w+tx;
                    accum[p] += first.y[size_t(sy)*first.y_stride+sx];
                    weight[p]++;
                }
        }
        const Motion n=bwd[k];
        const uint32_t reverse_num=time_den-time_num;
        const int bdx=scale_motion(n.dx,reverse_num,time_den);
        const int bdy=scale_motion(n.dy,reverse_num,time_den);
        for (int j=0;j<block_size && by+j<h;++j)
            for (int i=0;i<block_size && bx+i<w;++i) {
                const int sx=bx+i, sy=by+j;
                const int tx=sx + bdx;
                const int ty=sy + bdy;
                if (tx>=0 && tx<w && ty>=0 && ty<h) {
                    const size_t p=size_t(ty)*w+tx;
                    accum[p] += second.y[size_t(sy)*second.y_stride+sx];
                    weight[p]++;
                }
        }
    }
    for (int y=0;y<h;++y) for (int x=0;x<w;++x) {
        const size_t p=size_t(y)*w+x;
        if (weight[p]) out->y[p]=uint8_t(accum[p]/weight[p]);
        else out->y[p]=uint8_t((unsigned(first.y[size_t(y)*first.y_stride+x])+
                                unsigned(second.y[size_t(y)*second.y_stride+x]))/2);
    }

    // Chroma is blended at midpoint; luma motion vectors are not applied.
    // This keeps the reference path valid NV12, but limits chroma edge quality.
    for (int y=0;y<h/2;++y) for (int x=0;x<w;++x) {
        const size_t p=size_t(y)*w+x;
        out->uv[p]=uint8_t((unsigned(first.uv[size_t(y)*first.uv_stride+x])+
                            unsigned(second.uv[size_t(y)*second.uv_stride+x]))/2);
    }
    return true;
}

bool interpolate_midpoint_nv12(const Nv12View& first,
                               const Nv12View& second,
                               Nv12Buffer* out,
                               int block_size,
                               int search_radius) {
    return interpolate_at_nv12(first,second,out,1u,2u,block_size,search_radius);
}

} // namespace tesla_memc
