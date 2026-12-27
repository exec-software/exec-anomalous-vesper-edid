# Copyright (C) MMVIII - MMXXVI Execute Software.  All rights reserved.
# SPDX-License-Identifier: MIT
#
# A collector verifies the EDID header and checksum before passing four
# redacted, unsigned, little-endian words. Only the base block is in scope.
module vesper.edid

fn exec_anomalous_vesper_edid_word(value: i64) -> i64
  if value < 0 then return 0 end if
  if value > 4294967295 then return 0 end if
  return 1
end fn

# a, b, c contain bytes 0..11 of the first detailed timing descriptor.
# meta contains version, revision, feature support and descriptor flags.
# A nonzero return packs width, height and nominal millihertz at 0, 12, 24.
pub fn exec_anomalous_vesper_edid_timing(a: i64, b: i64, c: i64, meta: i64) -> i64
  if exec_anomalous_vesper_edid_word(a) == 0 then return 0 end if
  if exec_anomalous_vesper_edid_word(b) == 0 then return 0 end if
  if exec_anomalous_vesper_edid_word(c) == 0 then return 0 end if
  if exec_anomalous_vesper_edid_word(meta) == 0 then return 0 end if

  let version = meta & 65535
  if version != 0x0301 then
    if version != 0x0401 then return 0 end if
  end if
  if (meta & 0x00020000) == 0 then return 0 end if
  # Progressive, non-stereo timing with separate digital sync.
  if ((meta >> 24) & 0xf8) != 0x18 then return 0 end if

  let clock = a & 65535
  if clock == 0 then return 0 end if
  let width = ((a >> 16) & 255) + ((b & 0xf0) << 4)
  let height = ((b >> 8) & 255) + ((b >> 20) & 0xf00)
  if width < 64 then return 0 end if
  if height < 64 then return 0 end if
  let horizontal = (a >> 24) + ((b & 15) << 8)
  let vertical = ((b >> 16) & 255) + ((b >> 16) & 0xf00)

  let x_offset = (c & 255) + ((c >> 22) & 0x300)
  let x_pulse = ((c >> 8) & 255) + ((c >> 20) & 0x300)
  let y_offset = ((c >> 20) & 15) + ((c >> 22) & 0x30)
  let y_pulse = ((c >> 16) & 15) + ((c >> 20) & 0x30)
  if x_pulse == 0 then return 0 end if
  if y_pulse == 0 then return 0 end if
  if x_offset + x_pulse > horizontal then return 0 end if
  if y_offset + y_pulse > vertical then return 0 end if

  # EDID pixel clocks use 10 kHz units. The largest numerator is below
  # 2^40. Round once, after including both blanking intervals.
  let total = (width + horizontal) * (height + vertical)
  let millihertz = (clock * 10000000 + total / 2) / total
  if millihertz < 1000 then return 0 end if
  if millihertz > 1000000 then return 0 end if
  return width + (height << 12) + (millihertz << 24)
end fn
