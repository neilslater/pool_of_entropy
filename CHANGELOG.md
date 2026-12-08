# Changelog

## Unreleased

- Redact generator inspection and constructor diagnostics without changing explicit
  state exports or deterministic sequences. Clarify entropy, security, and trusted
  persistence guidance in a linked caveats document, retaining the gamer-focused
  rationale and historical Dieharder report.
- Correct public examples and return types, check executable examples, isolate
  spec fixtures, and verify built gem contents and isolated loading in CI.

- Raise the minimum supported Ruby version to 3.3.
- Normalize core construction sizes consistently and validate size and block
  index before requesting default entropy. Accept frozen explicit state strings.
- Treat entropy and adjustments as bytes regardless of string encoding, while
  preserving caller strings and existing ASCII/binary output sequences.
- Preserve generator state on invalid adjustment input and preserve existing
  modifiers when conversion fails, including whole `modify_next` batches.
