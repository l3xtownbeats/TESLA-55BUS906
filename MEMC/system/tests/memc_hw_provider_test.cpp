#include "memc_hw_backend.h"

#include <assert.h>
#include <stdio.h>

static tesla_memc_hw_caps g_caps = {};
static tesla_memc_hw_state g_state = {};

static tesla_memc_hw_status fake_probe(tesla_memc_hw_caps* caps) {
    *caps = g_caps;
    return TESLA_MEMC_HW_OK;
}
static tesla_memc_hw_status fake_get_state(tesla_memc_hw_state* state) {
    *state = g_state;
    return TESLA_MEMC_HW_OK;
}
static tesla_memc_hw_status fake_set_strength(uint32_t strength) {
    g_state.strength = strength;
    return TESLA_MEMC_HW_OK;
}
static tesla_memc_hw_status fake_set_enabled(uint32_t enabled) {
    g_state.enabled = enabled;
    return TESLA_MEMC_HW_OK;
}

static const tesla_memc_hw_provider kProvider = {
    TESLA_MEMC_HW_ABI_VERSION,
    sizeof(tesla_memc_hw_provider),
    fake_probe,
    fake_get_state,
    fake_set_strength,
    fake_set_enabled
};

extern "C" const tesla_memc_hw_provider* tesla_memc_vendor_provider(void) {
    return &kProvider;
}

static void reset_valid_caps() {
    g_caps = {};
    g_caps.struct_size = sizeof(g_caps);
    g_caps.abi_version = TESLA_MEMC_HW_ABI_VERSION;
    g_caps.capability_flags =
        TESLA_MEMC_CAP_GLOBAL_VIDEO_PIPELINE |
        TESLA_MEMC_CAP_ANDROID_VIDEO |
        TESLA_MEMC_CAP_HARDWARE_ME_MC |
        TESLA_MEMC_CAP_LOW_CPU_GPU_LOAD;
    g_caps.strength_min = TESLA_MEMC_STRENGTH_MIN;
    g_caps.strength_max = TESLA_MEMC_STRENGTH_MAX;
    g_caps.native_output_refresh_hz = 60;

    g_state = {};
    g_state.struct_size = sizeof(g_state);
}

int main() {
    reset_valid_caps();

    tesla_memc_hw_caps reported = {};
    reported.struct_size = sizeof(reported);
    assert(tesla_memc_hw_probe(&reported) == TESLA_MEMC_HW_OK);
    assert((reported.capability_flags & TESLA_MEMC_CAP_HARDWARE_ME_MC) != 0u);

    assert(tesla_memc_hw_set_strength(7) == TESLA_MEMC_HW_OK);
    assert(tesla_memc_hw_set_enabled(1) == TESLA_MEMC_HW_OK);

    tesla_memc_hw_state state = {};
    state.struct_size = sizeof(state);
    assert(tesla_memc_hw_get_state(&state) == TESLA_MEMC_HW_OK);
    assert(state.enabled == 1u);
    assert(state.strength == 7u);

    assert(tesla_memc_hw_set_strength(0) == TESLA_MEMC_HW_OK);
    assert(tesla_memc_hw_set_strength(10) == TESLA_MEMC_HW_OK);
    assert(tesla_memc_hw_set_strength(11) == TESLA_MEMC_HW_INVALID_ARGUMENT);
    assert(tesla_memc_hw_set_enabled(2) == TESLA_MEMC_HW_INVALID_ARGUMENT);

    // A PQ/ME label without the documented low-load guarantee is insufficient.
    reset_valid_caps();
    g_caps.capability_flags &= ~TESLA_MEMC_CAP_LOW_CPU_GPU_LOAD;
    reported.struct_size = sizeof(reported);
    assert(tesla_memc_hw_probe(&reported) == TESLA_MEMC_HW_UNSUPPORTED);
    assert(tesla_memc_hw_set_enabled(1) == TESLA_MEMC_HW_UNSUPPORTED);

    // A local player-only path is not accepted as system-wide MEMC.
    reset_valid_caps();
    g_caps.capability_flags &= ~TESLA_MEMC_CAP_GLOBAL_VIDEO_PIPELINE;
    assert(tesla_memc_hw_probe(&reported) == TESLA_MEMC_HW_UNSUPPORTED);

    // Android movie support is mandatory for this TV's primary use case.
    reset_valid_caps();
    g_caps.capability_flags &= ~TESLA_MEMC_CAP_ANDROID_VIDEO;
    assert(tesla_memc_hw_probe(&reported) == TESLA_MEMC_HW_UNSUPPORTED);

    // The backend must target the actual 60 Hz panel mode, not claim 120 Hz.
    reset_valid_caps();
    g_caps.native_output_refresh_hz = 120;
    assert(tesla_memc_hw_probe(&reported) == TESLA_MEMC_HW_UNSUPPORTED);

    puts("MEMC hardware provider capability tests passed.");
    return 0;
}
