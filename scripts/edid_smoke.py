# Copyright (C) MMVIII - MMXXVI Execute Software.  All rights reserved.
# SPDX-License-Identifier: MIT
"""Synthetic collector and Ny integration checks. Reads no host EDID."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import edid


def exec_anomalous_vesper_edid_fixture():
    base = bytearray(128)
    base[:8] = bytes.fromhex("00 ff ff ff ff ff ff 00")
    base[18:20] = bytes([1, 4])
    base[24] = 2
    base[54:66] = bytes.fromhex("02 3a 80 18 71 38 2d 40 58 2c 45 00")
    base[71] = 30
    base[127] = -sum(base[:127]) % 256
    return base


class exec_anomalous_vesper_edid_tests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.drm = Path(tmp.name).resolve()
        self.panel = self.drm / "card2-eDP-1"
        self.panel.mkdir()
        (self.panel / "status").write_bytes(b"connected\n")
        self.base = exec_anomalous_vesper_edid_fixture()
        (self.panel / "edid").write_bytes(self.base)

    def test_only_timing_crosses_the_boundary(self):
        self.base[8:18] = bytes(range(10))
        self.base[72:126] = b"X" * 54
        self.base[126] = 1
        self.base[127] = -sum(self.base[:127]) % 256
        (self.panel / "edid").write_bytes(self.base + bytes(128))
        values = edid.exec_anomalous_vesper_edid_collect(self.drm)
        self.assertEqual(values, (0x18803a02, 0x402d3871, 0x00452c58, 0x1e020401))
        result = subprocess.run([*vm, "probe", *map(str, values)], check=True,
                                capture_output=True, text=True)
        self.assertEqual(result.stdout.strip(), "Preferred timing    1920x1080    60000 mHz")

    def test_missing_short_and_long(self):
        for length in range(128):
            with self.assertRaises(ValueError):
                edid.exec_anomalous_vesper_edid_words(self.base[:length])
        with self.assertRaises(ValueError):
            edid.exec_anomalous_vesper_edid_words(self.base + bytes(1))
        (self.panel / "edid").unlink()
        with self.assertRaises(OSError):
            edid.exec_anomalous_vesper_edid_collect(self.drm)

    def test_header_and_checksum(self):
        for index in range(128):
            changed = self.base.copy()
            changed[index] ^= 1
            with self.assertRaises(ValueError):
                edid.exec_anomalous_vesper_edid_words(changed)
        self.base[0] = 1
        self.base[127] = -sum(self.base[:127]) % 256
        with self.assertRaises(ValueError):
            edid.exec_anomalous_vesper_edid_words(self.base)

    def test_disconnected_and_ambiguous(self):
        (self.panel / "status").write_bytes(b"disconnected\n")
        with self.assertRaises(ValueError):
            edid.exec_anomalous_vesper_edid_collect(self.drm)
        (self.panel / "status").write_bytes(b"connected\n")
        other = self.drm / "card1-eDP-2"
        other.mkdir()
        (other / "status").write_bytes(b"connected\n")
        with self.assertRaises(ValueError):
            edid.exec_anomalous_vesper_edid_collect(self.drm)

    def test_changing_observation(self):
        changed = self.base.copy()
        changed[8] ^= 1
        changed[127] = -sum(changed[:127]) % 256
        with patch.object(edid, "exec_anomalous_vesper_edid_read", side_effect=[self.base, changed]):
            with self.assertRaises(ValueError):
                edid.exec_anomalous_vesper_edid_collect(self.drm)
        with patch.object(edid, "exec_anomalous_vesper_edid_connector",
                          side_effect=[self.panel, self.drm / "card3-eDP-1"]):
            with self.assertRaises(ValueError):
                edid.exec_anomalous_vesper_edid_collect(self.drm)

    def test_invalid_input_has_no_timing_output(self):
        for words in (["0"] * 4, ["1"] * 3, ["4294967296", "1", "1", "1"], ["?", "1", "1", "1"]):
            result = subprocess.run([*vm, "probe", *words], capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, b"")


if __name__ == "__main__":
    vm = sys.argv[1:]
    unittest.main(argv=sys.argv[:1])
