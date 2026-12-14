# DexterLab AHB-Lite Backend

Version: 1.1.0

Release Date: TBD

Status:

```text
Stable
```

---

# Overview

This release documents the current stable implementation of the DexterLab AHB-Lite backend.

The backend implements the AHB-Lite execution layer of the DexterLab architecture and provides full compatibility with the DexterLab command model.

The implementation supports the complete DexterLab command set, timeout detection, defensive validation, standardized response reporting, and protocol-compliant AHB-Lite execution.

Unlike the AHB-FULL backend, the AHB-Lite backend does not support native burst classification through HBURST signaling.

All multibeat operations are executed using standard AHB-Lite transfer sequencing with parser-generated address progression.

Version 1.1.0 preserves the parser-driven address generation model and standardized AHB-Lite transfer execution architecture used throughout the DexterLab ecosystem.

---

# Core Features

```text
AHB-Lite Protocol Support

READ Support

WRITE Support

CHECK Support

BURST Operations

FIFO Operations

WRAP Operations

Parser-Generated Address Progression

Per-Beat Transfer Tracking

Per-Beat Wait-State Handling

Timeout Detection

Response Aggregation

Command Completion Tracking

Defensive Validation

Custom Master Compatibility
```

---

# Supported Commands

```text
READ

WRITE

CHECK

BURST_READ
BURST_WRITE
BURST_CHECK

FIFO_READ
FIFO_WRITE
FIFO_CHECK

WRAP_READ
WRAP_WRITE
WRAP_CHECK
```

---

# Execution Model

AHB-Lite does not include HBURST signaling.

Consequently, the backend does not distinguish between:

```text
INCR4

INCR8

INCR16

WRAP4

WRAP8

WRAP16

INCR
```

All multibeat operations execute through standard AHB-Lite sequencing:

```text
Beat 0 -> NONSEQ

Beat N -> SEQ
```

Address progression is always supplied by the DexterLab Parser.

The backend does not generate burst addresses internally.

Parser-generated command semantics define the address pattern while the backend provides protocol-compliant transfer execution.

---

# Address Ownership

A fundamental architectural rule is:

```text
Parser
    ↓
Address Generation

Backend
    ↓
Protocol Execution
```

The backend does not generate:

```text
Burst Addresses

FIFO Addresses

WRAP Addresses
```

internally.

Examples:

Incrementing sequence:

```text
Addr0

Addr1

Addr2

Addr3
```

FIFO sequence:

```text
Addr

Addr

Addr

Addr
```

WRAP sequence:

```text
Addr0

Addr1

Addr2

Addr3

Wrap

Addr0
```

All address progression is supplied by the Parser.

The backend validates received address information but never modifies parser-generated address progression.

---

# Wait-State Handling

The backend supports wait states on every transfer beat.

Example:

```text
Beat 0
    |
    +--> Wait State

Beat 1
    |
    +--> Wait State

Beat 2
    |
    +--> Wait State
```

Characteristics:

```text
Per-Beat Acceptance

Per-Beat Progress Tracking

Per-Beat Completion Handling

Per-Beat Recovery
```

Transactions advance only after:

```text
HREADY = 1
```

---

# Response Interface

Supported response signals:

```text
rsp_valid
rsp_data

rsp_err_valid
rsp_err_code

rsp_err_addr
rsp_err_beat
rsp_err_id

rsp_end_cmd
```

The response architecture is fully compatible with:

```text
AXI-Lite Backend

AHB-FULL Backend

AXI-FULL Backend
```

---

# Defensive Validation

The backend performs internal command validation.

Examples include:

```text
Alignment Validation

Boundary Validation

Burst Validation

WRAP Validation

Protocol Validation

Configuration Validation
```

This allows safe operation even when commands originate from custom hardware masters instead of the standard DexterLab Parser.

---

# Timeout Supervision

The backend includes a global timeout supervisor.

Monitored conditions:

```text
Read Transactions

Write Transactions

Multibeat Transfers

FIFO Operations

WRAP Operations

Per-Beat Transfer Progress

Slave Responsiveness
```

Timeout conditions are reported through the standard DexterLab error mechanism.

---

# Documentation

See:

```text
DexterLab AHB-Lite Backend.md

DexterLab AHB-Lite Architecture.md

DexterLab AHB-Lite Architecture Diagrams.md

DexterLab AHB-Lite Command Mapping.md

DexterLab AHB-Lite Timing Specification.md

DexterLab AHB-Lite Error Model.md

DexterLab AHB-Lite Integration Guide.md
```

for complete architectural and protocol information.

---

# Summary

This release documents the stable parser-driven implementation of the DexterLab AHB-Lite backend.

Key characteristics include:

```text
Parser-Generated Address Progression

AHB-Lite NONSEQ / SEQ Execution

Per-Beat Transfer Tracking

Per-Beat Wait-State Handling

Timeout Supervision

Defensive Validation

Standardized Response Generation

Deterministic Command Completion

Protocol-Compliant Operation
```

Version 1.1.0 documents the parser-driven AHB-Lite architecture in which command semantics and address progression remain externally generated while the backend provides deterministic protocol execution, timeout supervision, validation, and response handling.

---

# End of Document
