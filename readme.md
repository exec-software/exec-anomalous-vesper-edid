# Vesper EDID

Vesper EDID reads a display's advertised preferred timing for
[Anomalous](https://github.com/exec-software/exec-anomalous). The
[freestanding Ny driver](code/vesper/edid.ny) returns horizontal pixels,
vertical lines and a nominal refresh rate in millihertz. It can run in
the desktop service without a heap, a standard library or device access.

This pre-alpha supports the first detailed timing in a checked EDID
1.3 or 1.4 base block. It accepts progressive, non-stereo timings with
separate digital sync. The panel may be running at a different rate or
resolution. The driver does not change a mode or establish which adapter
owns the active output.

## Build and test

Use an x86-64 Linux host with Bash, Python 3 and a NIL Framework host SDK.
Set `NIL_SDK` to the directory containing `nilcompiler`, `nilinterpreter`,
`nilbuild` and `nilstd/`. The included Execute Starter Kit supplies Djinn.

```sh
sh setup.sh --name edid
.execute/djinn.an inspect
.execute/djinn.an audit --config djinn.edid.nildata
export NIL_SDK=/path/to/nil-sdk/bin
"$NIL_SDK/nilbuild" check --project nil.project.nildata --sdk "$NIL_SDK"
./scripts/edid.sh smoke
```

The smoke runs the decoder in the strict NIL VM and tests the Linux
collector with synthetic files. It needs no display hardware.

## Inspect a connected embedded panel

```sh
./scripts/edid.sh probe
```

The [Linux collector](scripts/edid.py) requires one connected eDP
connector. It reads the base block twice through DRM sysfs and checks
the connector again. Only four timing words pass to the Ny program.
It prints the preferred dimensions and nominal millihertz. Missing,
ambiguous, inconsistent or unsupported observations exit nonzero.
No EDID dump, serial number or model string is saved or printed.

## Integrate with Anomalous

Mount this repository at `vesper/edid`. Include only
`code/vesper/edid.ny` in the freestanding build. The collector must verify
the complete 128-byte base block before forwarding any timing information.
[ADR 0006](docs/adr/0006-validate-the-preferred-edid-timing.md) defines the
four words, the packed result, failure behavior and verification steps.

[Roadmap](docs/roadmap.md) · [Execute Starter Kit](https://github.com/exec-software/exec) ·
[Contributing](docs/agents.md) · [MIT license](license)
