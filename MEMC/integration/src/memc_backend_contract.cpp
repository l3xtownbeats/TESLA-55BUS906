#include "memc_backend_contract.h"

/*
 * Safe dispatcher placeholder.
 *
 * A real implementation must be supplied by the exact MTK/Skyworth vendor
 * tree after confirming the motion engine, driver ABI and display-pipeline
 * integration for board 9K53G/55G7A. This file deliberately does not guess
 * private ioctl numbers, sysfs paths, PQ commands or Factory Menu settings.
 */

extern "C" memc_status memc_probe(memc_caps *out_caps) {
    if (!out_caps) return MEMC_INVALID_ARGUMENT;
    *out_caps = {};
    out_caps->abi_version = MEMC_ABI_VERSION;
    return MEMC_UNAVAILABLE;
}

extern "C" memc_status memc_open(const memc_config *config) {
    if (!config) return MEMC_INVALID_ARGUMENT;
    return MEMC_UNAVAILABLE;
}

extern "C" memc_status memc_submit_frame(const memc_frame *frame) {
    if (!frame) return MEMC_INVALID_ARGUMENT;
    return MEMC_UNAVAILABLE;
}

extern "C" memc_status memc_acquire_interpolated_frame(memc_frame *out_frame,
                                                         uint32_t timeout_ms) {
    (void)timeout_ms;
    if (!out_frame) return MEMC_INVALID_ARGUMENT;
    return MEMC_UNAVAILABLE;
}

extern "C" memc_status memc_flush(void) {
    return MEMC_UNAVAILABLE;
}

extern "C" void memc_close(void) {
    /* No backend was opened. */
}
