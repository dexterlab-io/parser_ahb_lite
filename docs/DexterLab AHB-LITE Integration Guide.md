# DexterLab AHB-LITE Integration Guide

Version: 1.1.0

This document provides guidelines for integrating the DexterLab AHB-LITE backend into AHB-LITE based systems.

It covers:

- Clocking
- Reset strategy
- AHB-LITE bus integration
- Memory integration
- Peripheral integration
- Command interface integration
- Response interface integration
- Verification recommendations

The backend is designed to integrate cleanly into FPGA designs, SoC architectures, embedded systems, and verification environments while maintaining full compatibility with the DexterLab command architecture.

Version 1.1.0 preserves the parser-driven address generation model and standardized AHB-LITE transfer execution architecture.

---

# 1. Architecture Context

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

Responsibilities:

```text
Parser
    Command Semantics

Parser
    Address Generation

Parser
    FIFO Sequencing

Parser
    WRAP Sequencing

Backend
    Protocol Execution

Backend
    Defensive Validation

Backend
    Timeout Handling

Backend
    Response Generation

Backend
    Command Completion
```

The backend executes the supplied transaction sequence but does not generate addresses internally.

---

# 1.1 Supported Command Sources

The backend validates received command information but does not alter parser-generated address progression.

The backend is designed to support multiple command sources.

Examples include:

```text
DexterLab Parser

Custom VHDL Masters

Interrupt Handlers

Event-Driven State Machines

Application-Specific Controllers
```

The standard DexterLab flow uses the Parser as the primary command source.

However, the backend may also be driven directly by custom hardware logic.

For this reason, defensive validation is implemented internally.

---

# 2. Clock and Reset

## 2.1 Clock Domain

The backend is designed for a single synchronous clock domain.

Recommended configuration:

```text
Parser

Arbiter

AHB-LITE Backend

AHB-LITE Slave
```

all operating from the same system clock.

Benefits:

```text
Simplified Timing

Reduced Complexity

Deterministic Transfers
```

---

## 2.2 Reset Strategy

The backend provides:

```text
resetn
```

Characteristics:

```text
Active-Low Reset

Synchronous Release Recommended
```

Reset operation clears:

```text
FSM State

Transfer State

Response Logic

Timeout Logic
```

The backend returns to:

```text
idle
```

after reset.

---

# 3. Command Interface Integration

The backend receives commands through the standard DexterLab command interface.

Inputs:

```text
valid

cmd
```

Output:

```text
ready
```

Command structure:

```text
t_cmd_out
```

Typical fields include:

```text
cmd_addr

cmd_data

cmd_wstrb

cmd_len

cmd_id

cmd_lock
```

The command interface is protocol-independent.

---

# 4. Response Interface Integration

The backend implements the standard DexterLab response architecture.

---

## Response Control Interface

```text
t_rsp_out
```

Examples:

```text
rsp_ready

rsp_err_ready
```

---

## Response Interface

```text
t_rsp_in
```

Examples:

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

This interface is identical across all DexterLab backends.

---

# 5. AHB-LITE Master Interface

The backend operates as an AHB-LITE master.

Master outputs:

```text
HADDR

HTRANS

HWRITE

HSIZE

HPROT

HWDATA
```

Slave inputs:

```text
HRDATA

HREADY

HRESP
```

The system integrator is responsible for connecting these signals to the appropriate AHB-LITE infrastructure.

---

# 6. AHB-LITE Slave Requirements

Connected slaves should support:

```text
AHB-LITE Protocol Compliance

Read Transactions

Write Transactions

HREADY Handshaking

HRESP Responses
```

Recommended characteristics:

```text
Deterministic Timing

Consistent Wait-State Behavior

Stable Decode Logic
```

---

# 7. Address Progression Ownership

The backend executes the supplied sequence exactly as received and performs no local address generation.

A key integration concept is address ownership.

The Parser owns all address progression.

Examples:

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

The backend executes these sequences exactly as received.

No address generation is performed locally.

---

# 8. Multibeat Transfers

All multibeat transfers execute using standard AHB-LITE sequencing.

Example:

```text
Beat 0 -> NONSEQ

Beat 1 -> SEQ

Beat 2 -> SEQ

Beat 3 -> SEQ

...
```

This applies to:

```text
BURST Commands

FIFO Commands

WRAP Commands
```

The backend does not distinguish:

```text
INCR4

INCR8

INCR16

WRAP4

WRAP8

WRAP16
```

at the protocol level.

All multibeat command classes share the same AHB-LITE execution model regardless of parser-level semantics.

---

# 9. RAM Integration

Recommended memory characteristics:

```text
Contiguous Regions

Aligned Boundaries

Predictable Latencies

Stable Decode Logic
```

Typical examples:

```text
Block RAM

Distributed RAM

SRAM Controllers

SDRAM Controllers
```

The backend is compatible with all memory architectures that satisfy AHB-LITE timing requirements.

---

# 10. Peripheral Integration

Typical peripherals include:

```text
UART

SPI

GPIO

Timers

DMA Controllers

Configuration Registers
```

Recommended characteristics:

```text
Stable Register Maps

Predictable Timing

Non-Overlapping Regions
```

---

# 11. FIFO Integration

The backend supports:

```text
FIFO_READ

FIFO_WRITE

FIFO_CHECK
```

FIFO semantics are generated by the Parser.

Example sequence:

```text
A

A

A

A
```

The backend executes the constant-address sequence using standard AHB-LITE transfers.

No FIFO address handling logic exists inside the backend.

---

# 12. WRAP Integration

The backend supports:

```text
WRAP_READ

WRAP_WRITE

WRAP_CHECK
```

Wrap progression is generated by the Parser.

Example:

```text
Addr0

Addr1

Addr2

Addr3

Wrap

Addr0
```

The backend simply executes the supplied sequence.

No WRAP address generation logic exists inside the backend.


---

# 13. Wait-State Integration

The backend supports wait states on every beat.

Example:

```text
Beat 0

HREADY = 1

Beat 1

HREADY = 0

Beat 1 Retry

HREADY = 1
```

Characteristics:

```text
Per-Beat Progress Tracking

Per-Beat Stall Handling

Per-Beat Completion Detection

Per-Beat Recovery
```

System integration should therefore consider slaves that may stall continuously during multibeat transfers.

---

# 14. Timeout Supervision

The backend implements a global timeout supervisor.

The timeout mechanism monitors:

```text
Single Transfers

Multibeat Transfers

FIFO Operations

WRAP Operations
```

Recommended verification:

```text
Normal Completion

Wait-State Handling

Permanent Stall Conditions

Timeout Recovery

Per-Beat Transfer Progress
```

---

# 15. Multi-Master Systems

The backend can operate inside multi-master architectures.

Examples:

```text
CPU

DMA Controller

Custom Accelerator

Verification Master
```

Ownership management is not performed by the backend.

Arbitration remains an external responsibility.

---

# 16. Arbiter Integration

The backend does not perform arbitration.

Arbiter responsibilities include:

```text
Command Routing

Ownership Management

Scheduling

Response Routing

Locked Sequence Handling
```

The backend assumes ownership has already been granted.

---

## cmd_lock Handling

The backend supports:

```text
cmd_lock
```

Important:

```text
cmd_lock is interpreted by the Arbiter.
```

The backend itself does not modify AHB-LITE protocol behavior based on cmd_lock.

---

# 17. Verification Recommendations

Recommended validation order:

```text
READ

WRITE

CHECK

BURST_READ

BURST_WRITE

FIFO_READ

FIFO_WRITE

WRAP_READ

WRAP_WRITE
```

Then verify:

```text
Wait-State Handling

Timeout Detection

Error Reporting

rsp_end_cmd Generation
```

---

# 18. Integration Checklist

Before deployment verify:

```text
[ ] Clock Domain Verified

[ ] Reset Behavior Verified

[ ] AHB-LITE Connectivity Verified

[ ] HREADY Handling Verified

[ ] HRESP Handling Verified

[ ] BURST Operations Verified

[ ] FIFO Operations Verified

[ ] WRAP Operations Verified

[ ] Address Progression Verified

[ ] Defensive Validation Verified

[ ] Response Routing Verified

[ ] Timeout Detection Verified

[ ] rsp_end_cmd Verified

[ ] Regression Tests Passed
```

---

# 19. Related Documentation

Core architecture:

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture.md

DexterLab AHB-LITE Architecture Diagrams.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md

DexterLab AHB-LITE Error Model.md
```

Additional references:

```text
DexterLab AHB-LITE Address Map Guidelines.md

DexterLab AHB-LITE Quickstart Guide.md

DexterLab AHB-LITE Testbench Architecture.md
```

---

# 20. Summary

The AHB-LITE backend integrates cleanly into AHB-LITE based systems while maintaining full compatibility with the DexterLab architecture.

Key principles include:

```text
Parser-Owned Address Generation

Protocol-Compliant AHB-LITE Execution

Per-Beat Transfer Tracking

Per-Beat Wait-State Handling

Global Timeout Supervision

Defensive Validation

Standardized Response Architecture

Deterministic Command Completion

```

while supporting both the standard DexterLab Parser flow and custom hardware command sources.

Version 1.1.0 preserves the parser-driven execution architecture used throughout the DexterLab AHB-LITE backend and integration model.

---

# End of Document
