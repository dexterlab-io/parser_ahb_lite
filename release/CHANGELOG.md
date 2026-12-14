# DexterLab AHB-Lite Backend

Changelog

---

# [1.1.0] - Stable Documentation Alignment Release

## Changed

### Architecture Documentation Alignment

Standardized documentation across the complete AHB-Lite suite around the parser-driven execution model:

```text
Parser
    Address Generation

Parser
    Command Semantics

Backend
    Protocol Execution
```

Documentation now consistently identifies the Parser as the authoritative source of all address progression.

---

### Address Ownership Clarification

Clarified throughout the documentation that:

```text
Incrementing Sequences

FIFO Sequences

WRAP Sequences
```

are generated externally by the DexterLab Parser.

The backend:

```text
Executes Address Sequences

Validates Address Information

Does Not Generate Addresses

Does Not Modify Parser Progression
```

---

### Transfer Execution Documentation

Standardized description of multibeat execution:

```text
Beat 0 -> NONSEQ

Beat N -> SEQ
```

Applied consistently across:

```text
BURST Operations

FIFO Operations

WRAP Operations
```

---

### Wait-State Documentation

Standardized terminology across all documents:

```text
Per-Beat Progress Tracking

Per-Beat Acceptance

Per-Beat Completion Tracking

Per-Beat Recovery
```

---

### Timeout Documentation

Clarified timeout supervision behavior:

```text
Read Transactions

Write Transactions

Multibeat Transfers

FIFO Operations

WRAP Operations

Per-Beat Transfer Progress

Slave Responsiveness
```

---

### Verification Documentation

Expanded verification descriptions to include:

```text
Address Ownership Verification

Parser Ownership Verification

Per-Beat Completion Tracking

Multibeat Progress Validation
```

---

### Simulation Documentation

Updated:

```text
sim_ghdl.md

sim_vivado.md
```

to reflect:

```text
Parser-Driven Address Progression

Address Ownership Validation

AHB-Lite Transfer Sequencing

Per-Beat Wait-State Handling

Timeout Verification
```

---

### README Alignment

Updated project overview documentation to consistently describe:

```text
Parser-Generated Address Progression

AHB-Lite NONSEQ / SEQ Execution

Per-Beat Transfer Tracking

Defensive Validation

Deterministic Command Completion
```

---

# [1.0.0] - Initial Release

## Added

### Backend Infrastructure

```text
AHB-Lite Backend Architecture

AHB-Lite Command Translation Layer

AHB-Lite Read Path

AHB-Lite Write Path

Response Handling Infrastructure

Timeout Detection Infrastructure
```

---

### DexterLab Command Support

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

### AHB-Lite Transaction Execution

```text
NONSEQ Transfer Generation

SEQ Transfer Generation

Multibeat Execution

Parser-Generated Address Progression

Per-Beat Wait-State Handling
```

All multibeat operations are executed using standard AHB-Lite transfer sequencing.

The backend does not generate burst addresses internally.

---

### Response Architecture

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

Implemented according to the standard DexterLab response model.

---

### Defensive Validation

```text
Alignment Validation

Boundary Validation

Burst Validation

WRAP Validation

Protocol Validation

Configuration Validation

Timeout Handling
```

Backend validation operates independently from the command source.

---

### Command Source Support

```text
DexterLab Parser

Custom VHDL Masters

Interrupt Handlers

Event-Driven State Machines

Application-Specific Controllers
```

The backend does not require commands to originate from the DexterLab Parser.

---

### AHB-Lite Master Interface

Implemented AHB-Lite master signals:

```text
HADDR

HTRANS

HWRITE

HSIZE

HPROT

HWDATA
```

Slave-side interface:

```text
HRDATA

HREADY

HRESP
```

---

### Execution Model

The backend executes all multibeat operations using:

```text
Beat 0 -> NONSEQ

Beat N -> SEQ
```

Characteristics:

```text
Parser-Generated Address Sequences

Per-Beat Progress Tracking

Per-Beat Wait-State Handling

Deterministic Completion Reporting
```

---

### Timeout Supervision

```text
Read Timeout Detection

Write Timeout Detection

Multibeat Timeout Detection

Slave Responsiveness Monitoring
```

Integrated into the standard DexterLab error architecture.

---

### Verification Infrastructure

```text
GHDL Simulation Environment

Vivado XSIM Simulation Environment

Waveform Support

Debug Logging

Regression Testing
```

---

### Documentation

```text
DexterLab AHB-Lite Backend

DexterLab AHB-Lite Architecture

DexterLab AHB-Lite Architecture Diagrams

DexterLab AHB-Lite Command Mapping

DexterLab AHB-Lite Timing Specification

DexterLab AHB-Lite Error Model

DexterLab AHB-Lite Integration Guide

DexterLab AHB-Lite Address Map Guidelines

DexterLab AHB-Lite Quickstart Guide

DexterLab AHB-Lite Testbench Architecture
```

---

## Compatibility

Compatible with:

```text
DexterLab Parser v1.1.0
```

Supports the complete DexterLab command architecture.

---

## Notes

AHB-Lite does not include:

```text
HBURST
```

classification capabilities.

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

All multibeat commands are executed through standard AHB-Lite transfer sequencing while preserving DexterLab command semantics through parser-generated address progression.

---

# End of Document
