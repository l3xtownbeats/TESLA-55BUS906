# Android 10 / MT9602 system integration notes

## This is not an Android app

This directory defines a narrow system-side adapter contract. It does not create a video interpolation engine and does not pretend that a guessed MediaTek interface exists.

The intended final implementation is an OEM/vendor service plus a Settings UI, both linked to a documented hardware provider. The service must control a dedicated ME/MC/scaler block in the global display path so Android apps, protected video planes and (if supported by the hardware route) HDMI use the same engine.

## Why the provider is deliberately absent

No confirmed MEMC driver/API has been identified for the exact TESLA board:
- Core/Board: 9K53G / 55G7A;
- firmware prefix: MTK9602;
- Android 10 / API 29;
- panel module: 7694-55G7A0-TB01.

A nearby Skyworth 9K54B-55G7A MT9602 service document says MEMC No, but it is not the exact Tesla revision. The public MT9602 specification does not advertise MEMC.

There is no safe basis for guessing vendor ioctl numbers, sysfs paths, MediaTek PQ COM packet formats, UART commands, T-CON/I2C registers, or boot/panel firmware substitutions.

The adapter currently returns TESLA_MEMC_HW_UNAVAILABLE when no documented provider is linked. The Settings UI must show Недоступно, not Вкл., in that state.

## Requirements for a real provider

The provider must be developed against the exact MediaTek/Skyworth BSP and exact hardware revision, and must:
1. report a dedicated hardware ME/MC capability, not only AI-PQ or noise reduction;
2. confirm supported input routes and output refresh modes;
3. implement read-state, enable/disable and strength 0..10 through the vendor's documented API;
4. use hardware buffers and keep ongoing CPU/GPU load low;
5. fail safely if the engine is unsupported, in use, or unavailable.

## Integrating after OEM backend is confirmed

- Build this static library into the vendor/system service using the matching Android 10 BSP toolchain.
- Implement tesla_memc_vendor_provider() in an OEM-specific translation unit, using only the documented driver/HAL API.
- Run the capability probe at boot and when source routes change.
- Expose state to Settings through a privileged Binder service.
- Add slider/presets to the OEM Settings app; do not ship it as an ordinary sideloaded APK if true system-wide control is required.
- Update the display/PQ pipeline and HDMI receiver/scaler route only if the vendor BSP exposes those integration points.
- Test actual generated frames, scene cuts, judder, ghosting, A/V sync, thermal and frame-drop metrics.

This directory is the integration boundary only. Without the vendor BSP, hardware block and OEM API, it cannot be turned into a functional system MEMC driver from public Android APIs alone.
