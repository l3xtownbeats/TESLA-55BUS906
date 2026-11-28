#include "memc_hw_backend.h"

#include <assert.h>
#include <stdio.h>

int main() {
    tesla_memc_hw_caps caps = {};
    caps.struct_size = sizeof(caps);
    assert(tesla_memc_hw_probe(&caps) == TESLA_MEMC_HW_UNAVAILABLE);

    tesla_memc_hw_state state = {};
    state.struct_size = sizeof(state);
    assert(tesla_memc_hw_get_state(&state) == TESLA_MEMC_HW_UNAVAILABLE);

    assert(tesla_memc_hw_set_enabled(1) == TESLA_MEMC_HW_UNAVAILABLE);
    assert(tesla_memc_hw_set_strength(5) == TESLA_MEMC_HW_UNAVAILABLE);
    assert(tesla_memc_hw_set_strength(11) == TESLA_MEMC_HW_INVALID_ARGUMENT);
    assert(tesla_memc_hw_set_enabled(2) == TESLA_MEMC_HW_INVALID_ARGUMENT);

    puts("MEMC hardware adapter fail-closed tests passed.");
    return 0;
}
