"""Configure the native launcher on the release runner. Never echo input values."""

import os
import re
import sys
from pathlib import Path

MARKER = b"PG-TDLIB-REGISTRATION-v1"
SIZE = 36


def provision(exe):
    number = os.environ.pop("PARAGRAF_TG_API_ID", "")
    code = os.environ.pop("PARAGRAF_TG_API_HASH", "")
    if not (
        re.fullmatch("[1-9][0-9]{0,9}", number)
        and int(number) < 2**31
        and re.fullmatch("[a-fA-F0-9]{32}", code)
    ):
        raise ValueError("Missing or invalid Telegram application registration")
    data = exe.read_bytes()
    slot = MARKER + bytes(2 * SIZE - len(MARKER))
    if data.count(slot) != 1:
        raise ValueError("Missing or ambiguous native registration slot")
    # Conceals literal strings only. A distributed client cannot keep a shared secret.
    raw = int(number).to_bytes(4, "little") + code.encode("ascii")
    mask = os.urandom(SIZE)
    payload = mask + bytes(a ^ b for a, b in zip(raw, mask, strict=True))
    result = data.replace(slot, payload, 1)
    if code.encode("ascii") in result:
        raise ValueError("Unexpected plaintext registration")
    exe.write_bytes(result)


if __name__ == "__main__":
    provision(Path(sys.argv[1]))
