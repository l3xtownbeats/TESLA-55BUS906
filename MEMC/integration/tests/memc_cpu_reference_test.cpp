#include "memc_cpu_reference.h"

#include <algorithm>
#include <cassert>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <vector>

static uint8_t pattern(int x, int y) {
    uint32_t v = uint32_t(x)*73856093u ^ uint32_t(y)*19349663u;
    v ^= v >> 13;
    v *= 0x85ebca6bu;
    v ^= v >> 16;
    return uint8_t(v >> 24);
}

static void test_identity() {
    const int w=64,h=48;
    std::vector<uint8_t> y(size_t(w)*h), uv(size_t(w)*(h/2),128);
    for (int j=0;j<h;++j) for (int i=0;i<w;++i) y[size_t(j)*w+i]=pattern(i,j);
    tesla_memc::Nv12View a{y.data(),uv.data(),w,h,w,w};
    tesla_memc::Nv12View b{y.data(),uv.data(),w,h,w,w};
    tesla_memc::Nv12Buffer out;
    assert(tesla_memc::interpolate_midpoint_nv12(a,b,&out));
    assert(out.y==y);
    assert(out.uv==uv);
}

static void test_horizontal_translation() {
    const int w=64,h=48,shift=4;
    std::vector<uint8_t> y0(size_t(w)*h), y1(size_t(w)*h);
    std::vector<uint8_t> uv(size_t(w)*(h/2),128);
    for (int j=0;j<h;++j) for (int i=0;i<w;++i) {
        y0[size_t(j)*w+i]=pattern(i,j);
        y1[size_t(j)*w+i]=pattern(std::max(0,i-shift),j);
    }
    tesla_memc::Nv12View a{y0.data(),uv.data(),w,h,w,w};
    tesla_memc::Nv12View b{y1.data(),uv.data(),w,h,w,w};
    tesla_memc::Nv12Buffer out;
    assert(tesla_memc::interpolate_midpoint_nv12(a,b,&out,8,6));

    uint64_t motion_error=0, blend_error=0;
    unsigned count=0;
    // Exclude borders and partial blocks; ground truth is a half-pixel-grid
    // translation represented by the exact integer shift of two pixels.
    for (int j=8;j<h-8;++j) for (int i=16;i<w-16;++i) {
        const uint8_t expected=pattern(i-shift/2,j);
        const uint8_t naive=uint8_t((unsigned(y0[size_t(j)*w+i])+
                                     unsigned(y1[size_t(j)*w+i]))/2);
        motion_error += unsigned(std::abs(int(out.y[size_t(j)*w+i])-int(expected)));
        blend_error += unsigned(std::abs(int(naive)-int(expected)));
        ++count;
    }
    assert(count>0);
    const uint64_t motion_mae=motion_error/count;
    const uint64_t blend_mae=blend_error/count;
    std::printf("translation test: motion MAE=%llu, blend MAE=%llu\n",
                (unsigned long long)motion_mae,(unsigned long long)blend_mae);
    assert(motion_mae < blend_mae/4 + 1);
}

static void test_quarter_time_translation() {
    const int w=64,h=48,shift=4;
    std::vector<uint8_t> y0(size_t(w)*h), y1(size_t(w)*h);
    std::vector<uint8_t> uv0(size_t(w)*(h/2),16), uv1(size_t(w)*(h/2),240);
    for (int j=0;j<h;++j) for (int i=0;i<w;++i) {
        y0[size_t(j)*w+i]=pattern(i,j);
        y1[size_t(j)*w+i]=pattern(std::max(0,i-shift),j);
    }
    tesla_memc::Nv12View a{y0.data(),uv0.data(),w,h,w,w};
    tesla_memc::Nv12View b{y1.data(),uv1.data(),w,h,w,w};
    tesla_memc::Nv12Buffer out;
    assert(tesla_memc::interpolate_at_nv12(a,b,&out,1,4,8,6));
    assert(out.uv[0]==72);
    uint64_t error=0;
    unsigned count=0;
    for (int j=8;j<h-8;++j) for (int i=16;i<w-16;++i) {
        const uint8_t expected=pattern(i-1,j);
        error += unsigned(std::abs(int(out.y[size_t(j)*w+i])-int(expected)));
        ++count;
    }
    const uint64_t mae=error/count;
    std::printf("quarter-time translation MAE=%llu\\n",(unsigned long long)mae);
    assert(mae < 2);
    assert(!tesla_memc::interpolate_at_nv12(a,b,&out,0,4,8,6));
    assert(!tesla_memc::interpolate_at_nv12(a,b,&out,4,4,8,6));
    assert(!tesla_memc::interpolate_at_nv12(a,b,&out,1,0,8,6));
}

static void test_rejects_invalid_stride() {
    const int w=32,h=16;
    std::vector<uint8_t> y(size_t(w)*h), uv(size_t(w)*(h/2));
    tesla_memc::Nv12View a{y.data(),uv.data(),w,h,w-1,w};
    tesla_memc::Nv12View b{y.data(),uv.data(),w,h,w,w};
    tesla_memc::Nv12Buffer out;
    assert(!tesla_memc::interpolate_midpoint_nv12(a,b,&out));
}

int main() {
    test_identity();
    test_horizontal_translation();
    test_quarter_time_translation();
    test_rejects_invalid_stride();
    std::puts("All CPU reference tests passed.");
    return 0;
}
