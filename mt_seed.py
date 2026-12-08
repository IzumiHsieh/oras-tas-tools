#!/usr/bin/env python3
"""Reproduces the seed passed to the Mersenne Twister (function at 0x10d8e4).

seed = arg + (uint32_t)((time_ms * 1_000_000 - time_offset_ns) / 1_000_000)

arg  = low ^ high, where low/high are the last 8 bytes of
       SHA256(console_id as u64 LE || (salt & 0xFFFFF) as u32 LE)
       (CFG service GetTransferableId, command 3)
time_ms        = system time in ms since 2000-01-01 (3DS epoch)
time_offset_ns = config block 0x00030001 (user time offset), usually 0
"""
import hashlib
import struct
import time
from datetime import datetime, timezone

EPOCH_2000 = datetime(2000, 1, 1, tzinfo=timezone.utc)
DEFAULT_SALT = 0x55D


def transferable_id(console_id: int, salt: int = DEFAULT_SALT):
    """Returns (low, high) as GetTransferableId does."""
    data = struct.pack("<QI", console_id, salt & 0xFFFFF)
    digest = hashlib.sha256(data).digest()
    return struct.unpack("<II", digest[-8:])


def trunc_div(a: int, b: int) -> int:
    """C-style division, truncating toward zero."""
    q = abs(a) // abs(b)
    return q if (a < 0) == (b < 0) else -q


def now_ms_since_2000() -> int:
    return int((datetime.now(timezone.utc) - EPOCH_2000).total_seconds() * 1000)


def mt_seed(console_id: int, time_ms: int, time_offset_ns: int = 0,
            salt: int = DEFAULT_SALT) -> int:
    low, high = transferable_id(console_id, salt)
    arg = low ^ high
    elapsed = trunc_div(time_ms * 1_000_000 - time_offset_ns, 1_000_000)
    return (arg + elapsed) & 0xFFFFFFFF


if __name__ == "__main__":
    # Self-check against values captured in gdb
    assert transferable_id(0xAC630001339BC5D8) == (0x917D53CB, 0x73149A42)
    assert transferable_id(0x06B800004075233C) == (0xAA0CC13D, 0x23162FD7)
    ts = 0xC5E9BEEAD0  # first call result seen in the trace (ms since 2000)
    assert mt_seed(0xAC630001339BC5D8, ts) == 0xCC28B459
    print("self-check OK")

    cid = 0x06B800004075233C
    ms = now_ms_since_2000()
    print(f"console id : 0x{cid:016X}")
    print(f"time (ms)  : {ms}")
    print(f"seed now   : 0x{mt_seed(cid, ms):08X}")
