# DexterLab AHB-Lite Backend

Release Notes

Version: 1.1.0

Status:

```text
Initial Public Release
```

---

# Overview

Version 1.0.0 introduces the first public release of the DexterLab AHB-Lite backend.

The backend provides a complete translation layer between the DexterLab command architecture and the AMBA AHB-Lite protocol.

The implementation supports the complete DexterLab command set, multibeat command execution, timeout detection, defensive validation, and standardized response reporting.

Unlike the AHB-FULL backend, the AHB-Lite backend does not implement HBURST-based burst classification.

All multibeat operations are executed using standard AHB-Lite transfer sequencing with parser-generated address progression.

Version 1.1.0 formalizes the parser-driven address generation model and standardized AHB-Lite transfer execution architecture used throughout the DexterLab ecosystem.

---

# New Features

## Complete DexterLab Command Support

Supported commands:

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

The backend preserves DexterLab command semantics while executing protocol-compliant AHB-Lite transactions.

---

## Standardized AHB-Lite Execution

Multibeat commands are executed using:

```text
Beat 0 -> NONSEQ

Beat N -> SEQ
```

The backend supports:

```text
Single Transfers

Multibeat Transfers

FIFO Operations

WRAP Operations
```

while remaining fully compliant with the AHB-Lite protocol model.

---

## Parser-Generated Address Progression

Address sequencing is supplied by the DexterLab Parser.

The backend does not generate burst, FIFO, or WRAP addresses internally.

The backend validates received address information but does not modify parser-generated address progression.

Supported address modes include:

```text
Incrementing Sequences

FIFO Sequences

WRAP Sequences
```

This allows the Parser to remain the authoritative source of command semantics.

---

## Per-Beat Wait-State Handling

The backend supports wait states on any transfer.

Characteristics:

```text
Per-Beat Progress Tracking

Per-Beat Acceptance

Per-Beat Completion Handling

Per-Beat Recovery
```

Each beat advances only when accepted by the target slave.

---

## Standard DexterLab Response Interface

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

The response architecture is compatible with all DexterLab backend implementations.

---

## Timeout Supervision

Integrated timeout detection is supported.

Capabilities include:

```text
Read Timeout Detection

Write Timeout Detection

Multibeat Timeout Detection

Per-Beat Progress Monitoring

Deterministic Error Reporting

Command Termination
```

---

## Defensive Validation

The backend performs internal command validation.

Examples include:

```text
Alignment Validation

Boundary Validation

Burst Validation

WRAP Validation

Protocol Validation
```

This allows safe operation even when commands originate from custom hardware masters rather than the standard DexterLab Parser.

---

## Custom Master Compatibility

Commands may originate from:

```text
DexterLab Parser

Custom VHDL Masters

Interrupt Handlers

Event-Driven State Machines

Application-Specific Controllers
```

The backend does not depend on parser-specific behavior.

---

# Verification

The release includes:

```text
GHDL Simulation Environment

Vivado XSIM Simulation Environment

Functional Verification

Protocol Verification
```

Validation covers:

```text
Single Transfers

Multibeat Transfers

FIFO Operations

WRAP Operations

Address Ownership Verification

Wait-State Handling

Timeout Handling

Error Reporting

Command Completion
```

---

# Documentation

Documentation included with this release:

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

# Compatibility

Compatible with:

```text
DexterLab Parser v1.1.0
```

The parser remains independent of the selected backend implementation.

---

# Known Limitations

The AHB-Lite protocol does not include HBURST signaling.

Consequently:

```text
INCR4

INCR8

INCR16

WRAP4

WRAP8

WRAP16
```

cannot be distinguished at the bus level and are executed through standard AHB-Lite transfer sequencing.

Command semantics remain preserved by the Parser-generated address stream.

---

# Summary

Version 1.0.0 establishes the first complete release of the DexterLab AHB-Lite backend, providing:

```text
AHB-Lite Protocol Support

Complete DexterLab Command Compatibility

Parser-Generated Address Progression

AHB-Lite NONSEQ / SEQ Execution

Per-Beat Transfer Tracking

Per-Beat Wait-State Handling

Timeout Management

Defensive Validation

Standardized Response Reporting

Simulation and Verification Infrastructure
```

while maintaining protocol-compliant and deterministic AHB-Lite operation.

Version 1.1.0 documents the stable parser-driven AHB-Lite architecture in which command semantics and address progression remain externally generated while the backend provides deterministic protocol execution, timeout supervision, validation, and response handling.

---

# End of Document
