#pragma once
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define TESLA_MEMC_HW_ABI_VERSION 1u
#define TESLA_MEMC_STRENGTH_MIN 0
#define TESLA_MEMC_STRENGTH_MAX 10

typedef enum tesla_memc_hw_status {
    TESLA_MEMC_HW_OK = 0,
    TESLA_MEMC_HW_UNAVAILABLE = 1,
    TESLA_MEMC_HW_UNSUPPORTED = 2,
    TESLA_MEMC_HW_INVALID_ARGUMENT = 3,
    TESLA_MEMC_HW_IO_ERROR = 4
} tesla_memc_hw_status;

enum {
    TESLA_MEMC_CAP_GLOBAL_VIDEO_PIPELINE = 1u << 0,
    TESLA_MEMC_CAP_ANDROID_VIDEO = 1u << 1,
    TESLA_MEMC_CAP_HDMI_VIDEO = 1u << 2,
    TESLA_MEMC_CAP_HARDWARE_ME_MC = 1u << 3,
    TESLA_MEMC_CAP_LOW_CPU_GPU_LOAD = 1u << 4
};

typedef struct tesla_memc_hw_caps {
    uint32_t struct_size;
    uint32_t abi_version;
    uint32_t capability_flags;
    uint32_t strength_min;
    uint32_t strength_max;
    uint32_t native_output_refresh_hz;
    uint32_t reserved[8];
} tesla_memc_hw_caps;

typedef struct tesla_memc_hw_state {
    uint32_t struct_size;
    uint32_t enabled;
    uint32_t strength;
    uint32_t reserved[8];
} tesla_memc_hw_state;

/*
 * Implemented only by an OEM/BSP provider whose hardware interface is
 * documented for the exact 9K53G/55G7A revision.
 *
 * Do not implement this by guessing ioctl numbers, sysfs files, PQ COM
 * packets, UART commands or T-CON registers.
 */
typedef struct tesla_memc_hw_provider {
    uint32_t abi_version;
    uint32_t struct_size;
    tesla_memc_hw_status (*probe)(tesla_memc_hw_caps* caps);
    tesla_memc_hw_status (*get_state)(tesla_memc_hw_state* state);
    tesla_memc_hw_status (*set_strength)(uint32_t strength);
    tesla_memc_hw_status (*set_enabled)(uint32_t enabled);
} tesla_memc_hw_provider;

/* Queries linked vendor provider. Returns UNAVAILABLE if none exists. */
tesla_memc_hw_status tesla_memc_hw_probe(tesla_memc_hw_caps* caps);
tesla_memc_hw_status tesla_memc_hw_get_state(tesla_memc_hw_state* state);
tesla_memc_hw_status tesla_memc_hw_set_strength(uint32_t strength);
tesla_memc_hw_status tesla_memc_hw_set_enabled(uint32_t enabled);

#ifdef __cplusplus
}
#endif
