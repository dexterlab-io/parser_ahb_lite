# DexterLab AHB-LITE Address Map Guidelines

Version: 1.1.0

This document provides recommended guidelines for defining address maps used with the DexterLab AHB-LITE backend.

The backend itself does not impose a specific address-map structure.

Address allocation remains the responsibility of the system integrator.

Version 1.1.0 reflects the current AHB-LITE backend architecture and its parser-driven address sequencing model.

The recommendations in this document help ensure correct operation of:

- Single transfers
- Multibeat transfers
- FIFO operations
- WRAP operations
- Memory accesses
- Peripheral accesses

---

# 1. General Principles

Recommended address maps should provide:

```text
Deterministic Address Decoding

Clear Memory Segmentation

Predictable Address Progression

Peripheral Isolation

Long-Term Scalability
```

A recommended organization is:

```text
RAM Regions

Peripheral Regions

FIFO Regions

Reserved Regions
```

---

# 2. RAM Regions

RAM regions should occupy contiguous address ranges whenever possible.

Recommended characteristics:

```text
Contiguous Ranges

Aligned Boundaries

Predictable Decode Logic

Stable Timing Characteristics
```

Example:

```text
0x0000_0000 - 0x000F_FFFF   RAM0

0x0010_0000 - 0x001F_FFFF   RAM1
```

Recommended:

```text
Contiguous Memory Blocks

Documented Boundaries

Consistent Access Latency
```

---

# 3. Peripheral Regions

Peripheral regions should remain separate from memory regions.

Typical peripherals include:

```text
UART

SPI

GPIO

Timers

DMA Controllers

Configuration Registers

Status Registers
```

Example:

```text
0x4000_0000   UART

0x4000_1000   SPI

0x4000_2000   GPIO
```

Recommended characteristics:

```text
Fixed Locations

Simple Decode Logic

Non-Overlapping Ranges
```

---

# 4. FIFO Regions

FIFO-based peripherals should expose fixed addresses.

Example:

```text
0x5000_0000   TX FIFO

0x5000_0010   RX FIFO
```

Supported operations:

```text
FIFO_READ

FIFO_WRITE

FIFO_CHECK
```

FIFO semantics are preserved through parser-generated address sequences.

Example:

```text
A

A

A

A

A
```

The backend executes the supplied sequence without generating new addresses.

---

# 5. Multibeat Regions

The AHB-LITE backend executes multibeat transfers using standard AHB-LITE sequencing.

Typical transaction flow:

```text
NONSEQ

SEQ

SEQ

SEQ

...
```

All address progression is supplied by the Parser.

Examples:

```text
BURST_READ

BURST_WRITE

BURST_CHECK
```

Memory regions intended for multibeat access should:

```text
Remain Contiguous

Avoid Fragmentation

Support Sequential Access
```

---

# 6. WRAP Regions

The backend supports:

```text
WRAP_READ

WRAP_WRITE

WRAP_CHECK
```

Address wrap behavior is generated entirely by the Parser.

The backend does not create wrap sequences locally.

Example:

```text
Addr0

Addr1

Addr2

Addr3

Wrap

Addr0
```

Recommended characteristics:

```text
Power-of-Two Alignment

Clear Region Boundaries

Predictable Wrap Layout
```

---

# 7. Address Alignment

Recommended alignment:

```text
Word Alignment

Sequential Access Alignment

Wrap Boundary Alignment
```

Benefits:

```text
Improved Verification

Predictable Execution

Protocol Compliance

Simpler Debugging
```

---

# 8. Parser-Generated Address Progression

The Parser is responsible for defining address progression.

Examples include:

---

## Incrementing Sequence

```text
Addr0

Addr1

Addr2

Addr3
```

---

## FIFO Sequence

```text
Addr

Addr

Addr

Addr
```

---

## WRAP Sequence

```text
Addr0

Addr1

Addr2

Addr3

Wrap

Addr0
```

The backend executes the sequence exactly as received.

---

# 9. Address Validation

The DexterLab Parser performs semantic validation before commands reach the backend.

The backend validates the received address sequence but does not modify parser-generated address progression.

Examples include:

```text
4KB Boundary Checks

Burst Validation

FIFO Validation

WRAP Validation

Command Validation
```

The AHB-LITE backend additionally performs defensive validation.

This ensures safe operation when commands originate from:

```text
Custom VHDL Masters

Interrupt Handlers

Event-Driven Logic

Application-Specific Controllers
```

Additional backend validation may include:

```text
Alignment Validation

Boundary Validation

Burst Validation

Wrap Validation

Protocol Validation
```

---

# 10. Future Expansion

Recommended address-space allocation:

```text
Memory Region

Peripheral Region

FIFO Region

Reserved Expansion Region
```

Leaving unused address space simplifies future growth and integration.

---

# 11. Related Documentation

See:

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md

DexterLab AHB-LITE Error Model.md

DexterLab AHB-LITE Integration Guide.md
```

---

# 12. Summary

The AHB-LITE backend does not impose a specific address-map structure.

Address progression is always generated by the DexterLab Parser and may represent:

```text
Incrementing Sequences

FIFO Sequences

WRAP Sequences
```

Following these guidelines improves:

```text
Verification Simplicity

Protocol Compliance

Memory Utilization

Peripheral Integration

Long-Term Maintainability
```

while supporting the complete DexterLab command architecture.

Version 1.1.0 preserves the parser-driven address generation model used by the AHB-LITE backend.

---

# End of Document
