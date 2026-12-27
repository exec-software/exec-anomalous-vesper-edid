# Copyright (C) MMVIII - MMXXVI Execute Software.  All rights reserved.
# SPDX-License-Identifier: MIT
"""Linux development collector. Only the four timing words leave this process."""
from pathlib import Path
import re
import sys


def exec_anomalous_vesper_edid_words(block):
    if len(block) != 128 or block[:8] != bytes.fromhex("00 ff ff ff ff ff ff 00"):
        raise ValueError("Missing or malformed EDID base block")
    if sum(block) % 256:
        raise ValueError("Invalid EDID base checksum")
    timing = block[54:66] + bytes((block[18], block[19], block[24], block[71]))
    return tuple(int.from_bytes(timing[i:i + 4], "little") for i in range(0, 16, 4))


def exec_anomalous_vesper_edid_connector(drm):
    selected = None
    for node in drm.iterdir():
        if re.fullmatch(r"card[0-9]+-eDP-[0-9]+", node.name):
            with (node / "status").open("rb", buffering=0) as status:
                if status.read(32) != b"connected\n":
                    continue
            if selected is not None:
                raise ValueError("Multiple connected embedded panels")
            selected = node.resolve(strict=True)
    if selected is None:
        raise ValueError("No connected embedded panel")
    return selected


def exec_anomalous_vesper_edid_read(panel):
    # Stop at the base block. The descriptor and transfer policy cover
    # none of the optional extensions following byte 127.
    with (panel / "edid").open("rb", buffering=0) as stream:
        return stream.read(128)


def exec_anomalous_vesper_edid_collect(drm):
    panel = exec_anomalous_vesper_edid_connector(drm)
    first = exec_anomalous_vesper_edid_read(panel)
    second = exec_anomalous_vesper_edid_read(panel)
    if panel != exec_anomalous_vesper_edid_connector(drm) or first != second:
        raise ValueError("Panel changed during observation")
    return exec_anomalous_vesper_edid_words(first)


if __name__ == "__main__":
    try:
        print(*exec_anomalous_vesper_edid_collect(Path("/sys/class/drm")))
    except (OSError, ValueError) as error:
        sys.exit("Vesper EDID observation failed: " + str(error))
