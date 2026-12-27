# ADR 0006 — Validate the preferred EDID timing

Accepted on 2026-12-27.

## Context

An adapter ID and a list of pixel dimensions cannot describe the timing a
panel advertises. Two modes with identical dimensions can have different
refresh rates. Copying an entire EDID record into the desktop also exposes
identifiers that timing calculations do not need.

## Decision

Ship `exec-anomalous-vesper-edid` as an independently versioned driver in
the Vesper area. Use the same freestanding Ny decoder on the host and in
Anomalous. Keep firmware and Linux acquisition outside the decoder.

The collector must obtain all 128 bytes of the base block, check the header
`00 ff ff ff ff ff ff 00` and require the sum of all bytes modulo 256 to be
zero. On failure, withhold the observation or supply four zero words.
A checksum detects mistakes and cannot authenticate the source.

Call `exec_anomalous_vesper_edid_timing(a, b, c, meta)` with unsigned 32-bit
values zero-extended to Ny `i64`. Each row lists bytes from least to most
significant, using zero-based EDID offsets.

| Word | Base block offsets | Meaning |
| --- | --- | --- |
| `a` | 54–57 | Clock and low horizontal counts |
| `b` | 58–61 | High horizontal counts and vertical counts |
| `c` | 62–65 | Sync offsets and pulse widths |
| `meta` | 18, 19, 24, 71 | Version, revision, feature support and timing flags |

Require version 1.3 or 1.4, the preferred timing flag and a progressive,
non-stereo first descriptor with separate digital sync. Both active counts
must be at least 64. A zero clock or pulse width is invalid. Each offset
plus its pulse must fit within its own blanking interval.

Multiply the clock in 10 kHz units by 10,000,000 and divide by the product
of total horizontal and vertical counts, including blanking. Round once to
the nearest millihertz, rounding halves up. The initial display profile
accepts 1,000 through 1,000,000 mHz. This range is a local support limit.

A zero result means unavailable or unsupported. Otherwise bits 0–11 hold
the width, bits 12–23 hold the height and bits 24 and above hold nominal
millihertz. All arithmetic and the packed result fit in a signed 64-bit
integer.

## Tradeoffs

The four words exclude serial numbers, panel names, manufacture dates,
physical dimensions and optional extension blocks. This keeps the guest
interface small and makes the caller responsible for base-block integrity.
Panels advertising their desired timing only in an extension remain
unsupported. A later implementation can add a separate observation for
those panels. The result describes an advertised preference. Active
scanout, connector binding and mode programming require separate evidence.

The [Linux EDID structures](https://github.com/torvalds/linux/blob/master/include/drm/drm_edid.h)
and [detailed timing decoder](https://github.com/torvalds/linux/blob/master/drivers/gpu/drm/drm_edid.c)
provide field references. The [QEMU EDID generator](https://github.com/qemu/qemu/blob/master/hw/display/edid-generate.c)
provides a virtual display example.

## Verification

Follow the [build checks](../../readme.md). Run `./scripts/edid.sh smoke`
for 1080p at 60,000 mHz, packed high bits, rounding, invalid descriptors,
malformed base blocks, changes during observation and ambiguous connectors.
The integration fixture also verifies the exact four words and the printed
result. On a host with one connected eDP panel, run
`./scripts/edid.sh probe` and independently compare the preferred dimensions
and rounded clock calculation with the first detailed timing.
