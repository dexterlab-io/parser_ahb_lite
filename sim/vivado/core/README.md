# Vivado / XSIM Simulation Guide

DexterLab AHB-LITE Backend

Version: 1.1.0

This document describes the recommended Vivado / XSIM simulation workflow for the DexterLab AHB-LITE backend.

It covers:

- Project setup
- Compilation
- Elaboration
- Simulation
- Waveform debugging
- Protocol analysis
- Regression testing

The guide assumes a standard DexterLab verification environment and a Xilinx Vivado installation.

Version 1.1.0 reflects the current parser-driven AHB-LITE execution architecture and standardized multibeat transfer model.

---

# 1. Overview

Vivado XSIM provides a graphical simulation environment for the DexterLab AHB-LITE backend.

Typical use cases include:

```text
Protocol Verification

Waveform Analysis

Timing Inspection

Interactive Debugging

Error Investigation

Regression Validation
```

XSIM complements GHDL by providing detailed visibility into bus behavior and internal signal activity.

---

# 2. Verification Objectives

The simulation environment validates:

```text
READ

WRITE

CHECK

BURST Operations

FIFO Operations

WRAP Operations

Address Ownership Verification

Wait-State Handling

Timeout Handling

Error Reporting

Response Generation
```

Both protocol-level behavior and DexterLab-visible behavior are verified.

---

# 3. Simulation Architecture

Typical simulation hierarchy:

```text
+-----------------------------------+
|            Testbench              |
+-----------------------------------+
              |
              v
+-----------------------------------+
|         cmd_ahb_lite              |
+-----------------------------------+
              |
              v
+-----------------------------------+
|      AHB-LITE Slave Model         |
+-----------------------------------+
              |
              v
+-----------------------------------+
|         Memory Model              |
+-----------------------------------+
```

Additional infrastructure:

```text
Command Generator

Monitors

Scoreboard

Response Checkers
```

---

# 4. Vivado Compilation Flow

Typical simulation sequence:

```text
xvhdl

xelab

xsim
```

---

## VHDL Analysis

Compile all source files.

Example:

```bash
xvhdl --2008 <source_files>
```

Purpose:

```text
Syntax Validation

Dependency Resolution

Library Compilation
```

---

## Elaboration

Build the simulation hierarchy.

Example:

```bash
xelab tb_cmd_ahb_lite -debug typical
```

Purpose:

```text
Hierarchy Construction

Design Linking

Debug Preparation
```

---

## Simulation Launch

Run the simulator.

Batch mode:

```bash
xsim tb_cmd_ahb_lite
```

GUI mode:

```bash
xsim tb_cmd_ahb_lite -gui
```

---

# 5. Recommended Waveform Signals

---

## Command Interface

```text
valid

ready

cmd
```

---

## Response Interface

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

## AHB-LITE Interface

```text
HADDR

HTRANS

HWRITE

HSIZE

HPROT

HWDATA

HRDATA

HREADY

HRESP
```

---

## Internal Debug Signals

Recommended:

```text
FSM State

Transfer Tracking

Current Address

Current Command

Timeout Counter
```

These signals simplify diagnosis of protocol and sequencing issues.

---

# 6. Single Transfer Verification

The first validation stage should verify:

```text
READ

WRITE

CHECK
```

Expected behavior:

```text
HTRANS = NONSEQ
```

Verify:

```text
Address Acceptance

Data Integrity

Response Generation

Command Completion
```

Expected completion:

```text
rsp_end_cmd
```

for every command.

---

# 7. BURST Verification

Commands:

```text
BURST_READ

BURST_WRITE

BURST_CHECK
```

Example parser-generated sequence:

```text
Addr0

Addr1

Addr2

Addr3
```

Expected transfers:

```text
Beat 0 -> NONSEQ

Beat 1 -> SEQ

Beat 2 -> SEQ

Beat 3 -> SEQ
```

Verify:

```text
Address Progression

Parser Ownership Verification

Transfer Ordering

Beat Count

Response Aggregation
```

---

# 8. FIFO Verification

Commands:

```text
FIFO_READ

FIFO_WRITE

FIFO_CHECK
```

Expected parser-generated addresses:

```text
A

A

A

A
```

Expected transfers:

```text
NONSEQ

SEQ

SEQ

SEQ
```

Verify:

```text
Constant Address Behavior

Transfer Completion

Correct Responses
```

FIFO semantics originate from the Parser.

---

# 9. WRAP Verification

Commands:

```text
WRAP_READ

WRAP_WRITE

WRAP_CHECK
```

Expected parser-generated progression:

```text
Addr0

Addr1

Addr2

Addr3

Wrap

Addr0
```

Expected transfer pattern:

```text
NONSEQ

SEQ

SEQ

SEQ

...
```

Verify:

```text
Wrap Progression

Transfer Ordering

Response Generation
```

The backend must execute the supplied wrap sequence without modification.

---

# 10. HTRANS Verification

The backend derives all multibeat sequencing through HTRANS.

Single transfer:

```text
NONSEQ
```

Multibeat transfer:

```text
NONSEQ

SEQ

SEQ

SEQ

...
```

Verification should confirm:

```text
Correct First Beat

Correct SEQ Continuation

No Missing Transfers
```

---

# 11. Address Ownership Verification

A key architectural rule must be validated.

```text
Parser
    |
    +--> Address Progression

Backend
    |
    +--> Transaction Execution
```

The backend must execute:

```text
Incrementing Sequences

FIFO Sequences

WRAP Sequences
```

exactly as provided.

No additional address generation should occur internally.

---

# 12. Wait-State Verification

The backend supports wait states on every beat.

Example:

```text
Beat 0

NONSEQ

HREADY = 1


Beat 1

SEQ

HREADY = 0


Beat 1 Retry

SEQ

HREADY = 1


Beat 2

SEQ

HREADY = 0


Beat 2 Retry

SEQ

HREADY = 1
```

Verify:

```text
Per-Beat Stall Handling

Per-Beat Retry Behavior

Per-Beat Completion Tracking
```

---

# 13. Timeout Verification

The backend implements a global timeout supervisor.

Recommended tests:

```text
Permanent HREADY Low

Slave Non-Responsiveness

Infinite Wait-State Conditions

Multibeat Progress Stalls
```

Expected result:

```text
TIMEOUT
```

reported through:

```text
rsp_err_valid

rsp_err_code
```

and completed through:

```text
rsp_end_cmd
```

---

# 14. Error Injection

Recommended validation:

```text
SLVERR

TIMEOUT

BOUNDARY_ERR

BURST_ERR

PROT_ERR

WSTRB_ERR

ID_ERR
```

Verify:

```text
rsp_err_valid

rsp_err_code

rsp_err_addr

rsp_err_beat

rsp_err_id
```

and:

```text
rsp_end_cmd
```

---

# 15. Response Verification

Successful execution should generate:

```text
rsp_valid

rsp_data
```

Errors should generate:

```text
rsp_err_valid

rsp_err_code
```

Every command must terminate with:

```text
rsp_end_cmd
```

regardless of success or failure.

---

# 16. Regression Testing

Recommended regression suite:

```text
READ

WRITE

CHECK

BURST Length = 4

BURST Length = 8

BURST Length = 16

BURST Length = 31

FIFO Operations

WRAP Operations

Address Ownership Validation

Wait-State Scenarios

Timeout Scenarios

Error Injection
```

Each regression run should verify:

```text
Protocol Compliance

Command Semantics

Response Consistency

Completion Behavior
```

---

# 17. Interactive Debugging

Recommended workflow:

```text
1. Run Simulation

2. Open Waveform Viewer

3. Add Command Signals

4. Add AHB-LITE Signals

5. Add Response Signals

6. Add Internal Debug Signals
```

When debugging execution issues:

```text
Check HADDR

Check HTRANS

Check HREADY

Check HRESP

Check rsp_end_cmd
```

before investigating lower-level implementation details.

---

# 18. Related Documentation

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture.md

DexterLab AHB-LITE Architecture Diagrams.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md

DexterLab AHB-LITE Error Model.md

DexterLab AHB-LITE Testbench Architecture.md
```

---

# 19. Summary

Vivado XSIM provides a graphical verification environment for the DexterLab AHB-LITE backend.

Recommended validation includes:

```text
Single Transfers

BURST Operations

FIFO Operations

WRAP Operations

HTRANS Sequencing

Address Ownership Verification

Wait-State Handling

Timeout Detection

Error Reporting

Response Verification

Command Completion
```

Version 1.1.0 validates the parser-driven AHB-LITE execution model and ensures that supplied address sequences are executed without backend-generated address modification.

Together with waveform inspection, interactive debugging, and regression testing, XSIM provides complete validation coverage for the DexterLab AHB-LITE backend.

---

# End of Document
