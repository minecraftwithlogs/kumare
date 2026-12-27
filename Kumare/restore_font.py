"""Restore the packaged Material Symbols font, byte for byte."""
import gzip
import hashlib
import os
from pathlib import Path

font = Path(__file__).resolve().parent / "art" / "fonts" / "MaterialSymbolsRounded.ttf"
expected = "7e74e36533ccee12c2b81e75bfcf3ccf123d3bb7e7e46d65d94445f23db0c97c"
if not font.exists() or hashlib.sha256(font.read_bytes()).hexdigest() != expected:
    data = gzip.decompress(font.with_suffix(".ttf.gz").read_bytes())
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError("Material Symbols font checksum mismatch")
    temp = font.with_suffix(".ttf.tmp")
    temp.write_bytes(data)
    os.replace(temp, font)
