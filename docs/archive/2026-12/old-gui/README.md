# The old GUI, saved before it was replaced

Everything that lived only in Studio under `StarterGui` on 2026-12-25: 199 items with their sizes, colors and texts.

- **In Studio:** `ServerStorage.OldGuiBackup_20261225` is a full copy. Move its contents to `StarterGui` to use them again.
- **Here:** `old-gui.zst.b64` is the same list as text (JSON, packed with Zstd, then Base64). In Studio: `EncodingService:Base64Decode`, then `DecompressBuffer` with `Enum.CompressionAlgorithm.Zstd`.
- **The scripts** that used it are in Git at commit `3195b7e`.
