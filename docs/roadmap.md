# Vesper EDID roadmap

## Available

- Checked extraction of a preferred timing from a single connected eDP
  panel on Linux, with stable reads and a redacted transfer to Ny.
- Freestanding decoding of the first detailed timing in an EDID 1.3 or
  1.4 base block, including nominal refresh in millihertz.
- Hardware-independent tests for format, timing and acquisition failures.

## Next

Qualify firmware and native display-link collectors separately. Keep the
active scanout and advertised preferred timing distinct. Add explicit
extension support before interpreting timings from CTA or DisplayID.
A future connection event must retire the observation from a previous
panel before advertising a new preference.

See the [timing decision](adr/0006-validate-the-preferred-edid-timing.md)
and the [upstream kit roadmap](https://github.com/exec-software/exec/blob/610ead39ee131492a4c01c27546c0d43852876f5/docs/roadmap.md).
