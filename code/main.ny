# Copyright (C) MMVIII - MMXXVI Execute Software.  All rights reserved.
# SPDX-License-Identifier: MIT
# Development entry only. The guest imports vesper.edid directly.
module vesper_edid_host
import vesper.edid
import nil.std.core
import nil.std.io
import nil.std.system
import nil.std.text

fn exec_anomalous_vesper_edid_host_expected(width: i64, height: i64, rate: i64) -> i64
  return width + (height << 12) + (rate << 24)
end fn

fn exec_anomalous_vesper_edid_host_smoke()
  let a: i64 = 0x18803a02
  let b: i64 = 0x402d3871
  let c: i64 = 0x00452c58
  let meta: i64 = 0x1e020401
  let full_hd = exec_anomalous_vesper_edid_host_expected(1920, 1080, 60000)
  if exec_anomalous_vesper_edid_timing(a, b, c, meta) != full_hd then panic("1080p") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, 0x18020301) != full_hd then panic("EDID 1.3") end if

  # Both blanking intervals exceed 255. Each offset and pulse uses high bits.
  let wide = exec_anomalous_vesper_edid_host_expected(2560, 1440, 59768)
  if exec_anomalous_vesper_edid_timing(0x84008c8f, 0x512ca0a3, 0x5529362e, meta) != wide then
    panic("high bits and rounding")
  end if
  let virtual_panel = exec_anomalous_vesper_edid_host_expected(1280, 800, 59995)
  if exec_anomalous_vesper_edid_timing(0xc0002188, 0x301c2051, 0x40442640, 0x18060401) != virtual_panel then
    panic("virtual timing")
  end if
  if exec_anomalous_vesper_edid_timing(-1, b, c, meta) != 0 then panic("negative") end if
  if exec_anomalous_vesper_edid_timing(a, b + 4294967296, c, meta) != 0 then panic("oversize") end if
  if exec_anomalous_vesper_edid_timing(a, b, -1, meta) != 0 then panic("negative sync") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, meta + 4294967296) != 0 then panic("oversize meta") end if
  if exec_anomalous_vesper_edid_timing(0, 0, 0, 0) != 0 then panic("unavailable") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, 0x1e020402) != 0 then panic("version") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, 0x1e020201) != 0 then panic("revision") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, 0x1e000401) != 0 then panic("missing preferred flag") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, 0x9e020401) != 0 then panic("interlace") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, 0x3e020401) != 0 then panic("stereo") end if
  if exec_anomalous_vesper_edid_timing(a, b, c, 0x10020401) != 0 then panic("composite sync") end if
  if exec_anomalous_vesper_edid_timing(0x18800000, b, c, meta) != 0 then panic("zero clock") end if
  if exec_anomalous_vesper_edid_timing(0x18800001, b, c, meta) != 0 then panic("implausibly slow") end if
  if exec_anomalous_vesper_edid_timing(0x1040ffff, 0x000a4000, 0x00110101, meta) != 0 then panic("too fast") end if
  if exec_anomalous_vesper_edid_timing(0x18203a02, 0x402d3801, c, meta) != 0 then panic("short row") end if
  if exec_anomalous_vesper_edid_timing(a, 0x002d0071, c, meta) != 0 then panic("no active lines") end if
  if exec_anomalous_vesper_edid_timing(a, b, 0x00450058, meta) != 0 then panic("zero H pulse") end if
  if exec_anomalous_vesper_edid_timing(a, b, 0x00402c58, meta) != 0 then panic("zero V pulse") end if
  if exec_anomalous_vesper_edid_timing(a, b, 0x40452c58, meta) != 0 then panic("H sync outside blank") end if
  if exec_anomalous_vesper_edid_timing(a, b, 0x0c452c58, meta) != 0 then panic("V sync outside blank") end if
  println("Vesper EDID timing tests passed")
end fn

fn exec_anomalous_vesper_edid_host_word(index: i64) -> i64
  let digits = arg(index)
  if digits.len() > 10 or not is_numeric(digits) then return -1 end if
  return Convert.try_to_i64(digits).unwrap_or(-1)
end fn

fn main() -> i32
  if arg_count() == 1 and try_arg(0).unwrap_or("") == "smoke" then
    exec_anomalous_vesper_edid_host_smoke()
    return 0
  end if
  if arg_count() != 5 or try_arg(0).unwrap_or("") != "probe" then
    write_error("Expected smoke or probe followed by four timing words.\n")
    return 1
  end if
  let timing = exec_anomalous_vesper_edid_timing(
    exec_anomalous_vesper_edid_host_word(1), exec_anomalous_vesper_edid_host_word(2),
    exec_anomalous_vesper_edid_host_word(3), exec_anomalous_vesper_edid_host_word(4))
  if timing == 0 then
    write_error("No supported preferred timing in the base block.\n")
    return 1
  end if
  let width = Convert.i64_to_text(timing & 4095)
  let height = Convert.i64_to_text((timing >> 12) & 4095)
  let rate = Convert.i64_to_text(timing >> 24)
  println("Preferred timing    " + width + "x" + height + "    " + rate + " mHz")
  return 0
end fn
