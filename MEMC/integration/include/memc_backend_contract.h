#ifndef TESLA_MEMC_BACKEND_CONTRACT_H
#define TESLA_MEMC_BACKEND_CONTRACT_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define MEMC_ABI_VERSION 1u

typedef enum memc_status {
    MEMC_OK = 0,
    MEMC_UNAVAILABLE = 1,
    MEMC_NOT_INITIALIZED = 2,
    MEMC_INVALID_ARGUMENT = 3,
    MEMC_UNSUPPORTED_FORMAT = 4,
    MEMC_BACKEND_ERROR = 5
} memc_status;

typedef enum memc_pixel_format {
    MEMC_PIX_NV12 = 1,
    MEMC_PIX_P010 = 2
} memc_pixel_format;

typedef struct memc_caps {
    uint32_t abi_version;
    uint32_t backend_present;       /* 1 only after OEM hardware probe succeeds */
    uint32_t motion_estimation;     /* must be backed by actual engine */
    uint32_t motion_compensation;   /* must be backed by actual engine */
    uint32_t max_width;
    uint32_t max_height;
    uint32_t max_input_fps_num;
    uint32_t max_input_fps_den;
    uint32_t supported_formats_mask;
    uint32_t supports_hdr;
    uint32_t supports_protected_surfaces;
    uint32_t supports_hdmi_input;
} memc_caps;

typedef struct memc_frame {
    uint32_t width;
    uint32_t height;
    memc_pixel_format format;
    int64_t timestamp_ns;           /* monotonic clock */
    int32_t acquire_fence_fd;
    int32_t release_fence_fd;
    void *native_buffer;            /* opaque GraphicBuffer/AHardwareBuffer */
} memc_frame;

typedef struct memc_config {
    uint32_t output_rate_num;
    uint32_t output_rate_den;
    uint32_t strength;              /* vendor-defined range; expose only if documented */
    uint32_t low_latency;
    uint32_t preserve_cadence;
} memc_config;

/* Probe must be read-only. No guessed sysfs nodes or NVRAM writes. */
memc_status memc_probe(memc_caps *out_caps);

/* Fails with MEMC_UNAVAILABLE unless a verified OEM backend is registered. */
memc_status memc_open(const memc_config *config);
memc_status memc_submit_frame(const memc_frame *frame);
memc_status memc_acquire_interpolated_frame(memc_frame *out_frame,
                                             uint32_t timeout_ms);
memc_status memc_flush(void);
void memc_close(void);

#ifdef __cplusplus
}
#endif

#endif
