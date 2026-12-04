/*
 * CPU reference frame interpolator (NV12, 8-bit luma/chroma).
 * Experimental offline/reference implementation only:
 * - coarse-to-fine integer block matching on Y plane;
 * - bidirectional motion search;
 * - temporal warping with hole fallback.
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
                            int x, int y, int dx, int dy,
                            int block, int sample_step) {
    int sum = 0;
    for (int j=0; j<block; j+=sample_step) {
        const uint8_t* pa = a.y + (y+j)*a.y_stride + x;
        const uint8_t* pb = b.y + (y+j+dy)*b.y_stride + x+dx;
        for (int i=0; i<block; i+=sample_step)
            sum += std::abs(int(pa[i])-int(pb[i]));
    }
    return sum;
}

/*
 * Coarse-to-fine diamond search:
 *  - sample every second luma pixel during the broad search;
 *  - use progressively smaller diamond steps;
 *  - refine the winner with full-resolution SAD in a 3x3 neighborhood.
 * This lowers work versus exhaustive search but is still a CPU reference,
 * not a real-time 4K implementation.
 */
static Motion search(const Nv12View& a, const Nv12View& b,
                     int x, int y, int block, int radius) {
    Motion best{0,0};
    int best_cost=sad_block(a,b,x,y,0,0,block,2);
    int step=1;
    while (step*2<=radius) step*=2;

    while (step>=1) {
        bool improved=true;
        while (improved) {
            improved=false;
            Motion candidate=best;
            int candidate_cost=best_cost;
            for (int dy=-step;dy<=step;dy+=step) {
                for (int dx=-step;dx<=step;dx+=step) {
                    if (dx==0 && dy==0) continue;
                    const int tx=best.dx+dx, ty=best.dy+dy;
                    if (tx < -x || ty < -y ||
                        tx > b.width-x-block || ty > b.height-y-block ||
                        tx < -radius || tx > radius ||
                        ty < -radius || ty > radius) continue;
                    const int cost=sad_block(a,b,x,y,tx,ty,block,2);
                    if (cost<candidate_cost) {
                        candidate_cost=cost;
                        candidate={tx,ty};
                    }
                }
            }
            if (candidate.dx!=best.dx || candidate.dy!=best.dy) {
                best=candidate;
                best_cost=candidate_cost;
                improved=true;
            }
        }
        step/=2;
    }

    // Full-pixel refinement around the coarse result.
    Motion refined=best;
    int refined_cost=0x7fffffff;
    for (int dy=best.dy-1;dy<=best.dy+1;++dy) {
        for (int dx=best.dx-1;dx<=best.dx+1;++dx) {
            if (dx < -x || dy < -y ||
                dx > b.width-x-block || dy > b.height-y-block ||
                dx < -radius || dx > radius ||
                dy < -radius || dy > radius) continue;
            const int cost=sad_block(a,b,x,y,dx,dy,block,1);
            if (cost<refined_cost) { refined_cost=cost; refined={dx,dy}; }
        }
    }
    return refined;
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

    // Bidirectional temporal warp. Each source contributes one sample; collisions are averaged.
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

    // Chroma is temporally blended but not motion-warped. This is valid NV12
    // storage, but chroma edges can still ghost during saturated motion.
    for (int y=0;y<h/2;++y) for (int x=0;x<w;++x) {
        const size_t p=size_t(y)*w+x;
        const uint64_t a=uint64_t(first.uv[size_t(y)*first.uv_stride+x]);
        const uint64_t b=uint64_t(second.uv[size_t(y)*second.uv_stride+x]);
        const uint64_t weighted=a*(time_den-time_num)+b*time_num;
        out->uv[p]=uint8_t((weighted+time_den/2)/time_den);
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
