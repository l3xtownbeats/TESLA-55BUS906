#include "memc_hw_backend.h"

#include <stddef.h>

#if defined(__GNUC__)
extern "C" const tesla_memc_hw_provider* tesla_memc_vendor_provider(void)
    __attribute__((weak));
#else
extern "C" const tesla_memc_hw_provider* tesla_memc_vendor_provider(void);
#endif

/*
 * No MEMC driver/API is confirmed for this exact TV yet.
 * All operations fail closed until an OEM provider built against the
 * matching vendor BSP and documented interface is supplied.
 */
static const tesla_memc_hw_provider* provider() {
#if defined(__GNUC__)
    if (tesla_memc_vendor_provider == nullptr) return nullptr;
#endif
    const tesla_memc_hw_provider* p = tesla_memc_vendor_provider();
    if (p == nullptr) return nullptr;
    if (p->abi_version != TESLA_MEMC_HW_ABI_VERSION) return nullptr;
    if (p->struct_size < sizeof(tesla_memc_hw_provider)) return nullptr;
    if (p->probe == nullptr || p->get_state == nullptr ||
        p->set_strength == nullptr || p->set_enabled == nullptr) return nullptr;
    return p;
}

extern "C" tesla_memc_hw_status tesla_memc_hw_probe(tesla_memc_hw_caps* caps) {
    if (caps == nullptr || caps->struct_size < sizeof(tesla_memc_hw_caps))
        return TESLA_MEMC_HW_INVALID_ARGUMENT;
    const tesla_memc_hw_provider* p = provider();
    if (p == nullptr) return TESLA_MEMC_HW_UNAVAILABLE;
    tesla_memc_hw_caps tmp = {};
    tmp.struct_size = sizeof(tmp);
    const tesla_memc_hw_status status = p->probe(&tmp);
    if (status != TESLA_MEMC_HW_OK) return status;
    if ((tmp.capability_flags & TESLA_MEMC_CAP_HARDWARE_ME_MC) == 0u)
        return TESLA_MEMC_HW_UNSUPPORTED;
    if (tmp.strength_min != TESLA_MEMC_STRENGTH_MIN ||
        tmp.strength_max != TESLA_MEMC_STRENGTH_MAX)
        return TESLA_MEMC_HW_UNSUPPORTED;
    *caps = tmp;
    return TESLA_MEMC_HW_OK;
}

extern "C" tesla_memc_hw_status tesla_memc_hw_get_state(tesla_memc_hw_state* state) {
    if (state == nullptr || state->struct_size < sizeof(tesla_memc_hw_state))
        return TESLA_MEMC_HW_INVALID_ARGUMENT;
    const tesla_memc_hw_provider* p = provider();
    if (p == nullptr) return TESLA_MEMC_HW_UNAVAILABLE;
    tesla_memc_hw_state tmp = {};
    tmp.struct_size = sizeof(tmp);
    const tesla_memc_hw_status status = p->get_state(&tmp);
    if (status != TESLA_MEMC_HW_OK) return status;
    if (tmp.enabled > 1u || tmp.strength > TESLA_MEMC_STRENGTH_MAX)
        return TESLA_MEMC_HW_IO_ERROR;
    *state = tmp;
    return TESLA_MEMC_HW_OK;
}

extern "C" tesla_memc_hw_status tesla_memc_hw_set_strength(uint32_t strength) {
    if (strength > TESLA_MEMC_STRENGTH_MAX)
        return TESLA_MEMC_HW_INVALID_ARGUMENT;
    const tesla_memc_hw_provider* p = provider();
    if (p == nullptr) return TESLA_MEMC_HW_UNAVAILABLE;
    tesla_memc_hw_caps caps = {};
    caps.struct_size = sizeof(caps);
    const tesla_memc_hw_status status = p->probe(&caps);
    if (status != TESLA_MEMC_HW_OK) return status;
    if ((caps.capability_flags & TESLA_MEMC_CAP_HARDWARE_ME_MC) == 0u)
        return TESLA_MEMC_HW_UNSUPPORTED;
    return p->set_strength(strength);
}

extern "C" tesla_memc_hw_status tesla_memc_hw_set_enabled(uint32_t enabled) {
    if (enabled > 1u) return TESLA_MEMC_HW_INVALID_ARGUMENT;
    const tesla_memc_hw_provider* p = provider();
    if (p == nullptr) return TESLA_MEMC_HW_UNAVAILABLE;
    tesla_memc_hw_caps caps = {};
    caps.struct_size = sizeof(caps);
    const tesla_memc_hw_status status = p->probe(&caps);
    if (status != TESLA_MEMC_HW_OK) return status;
    if ((caps.capability_flags & TESLA_MEMC_CAP_HARDWARE_ME_MC) == 0u)
        return TESLA_MEMC_HW_UNSUPPORTED;
    return p->set_enabled(enabled);
}
