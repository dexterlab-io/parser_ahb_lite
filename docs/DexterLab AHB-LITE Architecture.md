# DexterLab AHB-LITE Architecture

Version: 1.1.0

This document describes the internal architecture of the DexterLab AHB-LITE backend.

The AHB-LITE backend translates protocol-independent DexterLab commands into protocol-compliant AHB-LITE transactions while preserving the command semantics defined by the DexterLab architecture.

Unlike the AHB-FULL backend, the AHB-LITE backend does not implement HBURST-based burst classification and does not generate address progression internally.

All address sequencing is supplied by the DexterLab Parser.

Version 1.1.0 preserves the parser-driven execution model used throughout the AHB-LITE backend architecture.

The backend is fully synchronous and operates within a single clock domain.

For architecture diagrams refer to:

```text
DexterLab AHB-LITE Architecture Diagrams.md
```

---

# 1. Overview

The backend receives commands through the standard DexterLab command interface:

```text
t_cmd_out
```

and executes them on an AHB-LITE bus.

Supported commands include:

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

WSTRB Operations
```

The backend preserves full compatibility with the DexterLab command architecture.

---

# 2. Architecture Context

The AHB-LITE backend operates within the standard DexterLab architecture.

```text
Parser / Master
        |
        v
     Arbiter
        |
        v
 AHB-LITE Backend
        |
        v
    AHB-LITE Bus
```

The backend is responsible for:

```text
Protocol Execution

Transfer Sequencing

Timeout Supervision

Response Generation

Error Reporting

Defensive Validation
```

The Parser remains responsible for command semantics and address progression.

---

# 2.1 Backend Independence

Although the DexterLab Parser is the primary command source, the backend is designed to operate independently.

Commands may originate from:

```text
DexterLab Parser

Custom VHDL Masters

Interrupt Handlers

Event-Driven State Machines

Application-Specific Controllers
```

The backend therefore performs defensive validation internally.

---

# 3. Architectural Principle

The fundamental architecture rule is:

```text
Parser
    ↓
Address Generation

Backend
    ↓
Protocol Execution
```

The backend executes the supplied address sequence but does not generate addresses on its own.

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

All sequences are generated before reaching the backend.

The backend validates received address information but does not alter parser-generated address progression.

---

# 4. Architecture Blocks

The backend is composed of several cooperating blocks.

---

# 4.1 Command Decode Unit

Responsibilities:

```text
Command Decoding

Command Classification

Attribute Extraction

Transfer Preparation

WSTRB Extraction
```

Outputs:

```text
Read / Write Selection

Address Information

Execution Request
```

---

# 4.2 Command Validation Unit

The backend performs defensive validation independently from the Parser.

Responsibilities:

```text
Alignment Validation

Boundary Validation

Burst Validation

WRAP Validation

Protocol Validation

Configuration Validation
```

These checks provide protection for direct hardware command sources.

---

# 4.3 Transaction Controller

The Transaction Controller executes the incoming command sequence.

Responsibilities:

```text
Transfer Scheduling

Beat Tracking

HTRANS Generation

Transfer Completion Tracking

Wait-State Tracking
```

Unlike AHB-FULL:

```text
No HBURST Classification

No Native Burst Selection

No Local Address Generation
```

---

# 4.4 AHB-LITE Protocol Engine

The protocol engine controls all bus interactions.

Responsibilities:

```text
HADDR Generation

HTRANS Generation

HWRITE Generation

HSIZE Generation

HPROT Generation

Read Execution

Write Execution
```

Supported transfer phases:

```text
Address Phase

Data Phase

Response Phase
```

---

# 4.5 Read Controller

Responsibilities:

```text
Read Transfer Execution

HRDATA Capture

Read Completion Detection

Response Generation
```

Signals:

```text
HADDR

HTRANS

HRDATA
```

---

# 4.6 Write Controller

Responsibilities:

```text
Write Transfer Execution

HWDATA Handling

Write Completion Detection

Response Generation
```

Signals:

```text
HADDR

HTRANS

HWDATA
```

---

# 4.7 Timeout Supervisor

The backend implements a global timeout mechanism.

Responsibilities:

```text
Transfer Monitoring

Per-Beat Progress Monitoring

Timeout Detection

Error Generation
```

Timeout detection applies to:

```text
Single Transfers

Multibeat Transfers

FIFO Operations

WRAP Operations
```

---

# 4.8 Response Handler

The Response Handler converts execution results into standard DexterLab responses.

Responsibilities:

```text
Response Formatting

Response Aggregation

Error Translation

Command Completion Tracking
```

Outputs:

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

---

# 5. Multibeat Execution Model

AHB-LITE does not support HBURST classification.

Consequently:

```text
INCR4

INCR8

INCR16

WRAP4

WRAP8

WRAP16
```

cannot be distinguished at the protocol level.

All multibeat operations execute through standard AHB-LITE sequencing.

Example:

```text
Beat 0 -> NONSEQ

Beat 1 -> SEQ

Beat 2 -> SEQ

Beat 3 -> SEQ

...
```

This behavior applies to:

```text
BURST

FIFO

WRAP
```

commands.

---

# 6. Wait-State Model

Wait states may occur on any transfer.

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
Per-Beat Wait-State Handling

Per-Beat Completion Tracking

Per-Beat Acceptance
```

The backend advances only after the current transfer has completed.

---

# 7. Internal FSM

The backend uses a deterministic execution FSM.

Typical execution flow:

```text
idle
   |
   v
address phase
   |
   v
data phase
   |
   v
response phase
   |
   v
idle
```

Additional states may be used internally for:

```text
Timeout Handling

Error Handling

Transfer Tracking
```

---

# 8. Data Path

Address progression remains externally supplied by the Parser.

The primary data path contains:

```text
Command Decode

Validation Logic

Transaction Controller

Read Controller

Write Controller

Timeout Supervisor

Response Handler
```

Data transfers use:

```text
HWDATA

HRDATA
```

All beat tracking is handled in real time.

---

# 9. Error Handling Integration

Errors may originate from:

```text
Validation Logic

Boundary Checks

Burst Checks

Timeout Detection

Protocol Execution

Slave Responses
```

Errors are reported through:

```text
rsp_err_valid

rsp_err_code

rsp_err_addr

rsp_err_beat

rsp_err_id
```

Detailed behavior is documented in:

```text
DexterLab AHB-LITE Error Model.md
```

---

# 10. Command Completion Model

The backend follows the standard DexterLab completion model.

Completion occurs through:

```text
rsp_end_cmd
```

Sequence:

```text
Last Beat Complete
        |
        v
Response Generated
        |
        v
rsp_end_cmd
```

A command is not considered complete until:

```text
rsp_end_cmd = '1'
```

has been generated.

---

# 11. Related Documentation

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture Diagrams.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md

DexterLab AHB-LITE Error Model.md

DexterLab AHB-LITE Integration Guide.md
```

---

# 12. Summary

The AHB-LITE backend provides a protocol-compliant execution layer for the DexterLab architecture.

The backend combines:

```text
Command Execution

Protocol Translation

Parser-Generated Address Progression

Per-Beat Transfer Management

Timeout Supervision

Defensive Validation

Response Aggregation

Command Completion Tracking
```

while leaving command semantics and address progression entirely under the control of the DexterLab Parser.

Version 1.1.0 preserves the parser-driven address generation model and AHB-LITE transaction sequencing architecture used throughout the DexterLab ecosystem.

---

# End of Document
