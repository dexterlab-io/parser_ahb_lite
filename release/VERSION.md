# DexterLab AHB-Lite Backend

Version: 1.0.0

Release Date: TBD

Status:

```text
Stable
```

---

# Overview

This release introduces the first public version of the DexterLab AHB-Lite backend.

The backend implements the AHB-Lite execution layer of the DexterLab architecture and provides full compatibility with the DexterLab command model.

The implementation supports the complete DexterLab command set, timeout detection, defensive validation, standardized response reporting, and protocol-compliant AHB-Lite execution.

Unlike the AHB-FULL backend, the AHB-Lite backend does not support native burst classification through HBURST signaling.

All multibeat operations are executed using standard AHB-Lite transfer sequencing with parser-generated address progression.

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

---

# Wait-State Handling

Wait-state handling is performed on a per-beat basis.

Characteristics:

```text
Wait State on Beat 0

Wait State on Beat 1

Wait State on Beat 2

...

Wait State on Beat N
```

Each transfer advances only after the current beat has been accepted.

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

Monitored conditions include:

```text
Read Transactions

Write Transactions

Multibeat Progress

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

# End of Document
