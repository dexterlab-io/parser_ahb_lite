# GHDL Simulation Guide

DexterLab AHB-LITE Backend

Version: 1.1.0

This document describes the recommended GHDL simulation workflow for the DexterLab AHB-LITE backend.

It covers:

- Compilation
- Elaboration
- Simulation
- Waveform generation
- Debugging
- Regression testing

The guide assumes a standard DexterLab project structure and a GHDL-based verification environment.

Version 1.1.0 reflects the current parser-driven AHB-LITE execution architecture and its standardized multibeat transfer model.

---

# 1. Overview

GHDL is the primary command-line simulation environment for the AHB-LITE backend.

Typical use cases include:

```text
Functional Verification

Regression Testing

Automated CI Flows

Debug Logging

Waveform Generation

Protocol Validation
```

The verification environment supports:

```text
Single Transfers

BURST Operations

FIFO Operations

WRAP Operations

Wait-State Handling

Timeout Detection

Error Injection

Response Verification
```

---

# 2. Simulation Architecture

Typical simulation hierarchy:

```text
Testbench
     |
     v
AHB-LITE Backend
     |
     v
AHB-LITE Slave Model
     |
     v
Memory Model
```

Verification infrastructure:

```text
Command Generator

Backend Under Test

AHB-LITE Models

Monitors

Scoreboard

Response Checkers
```

---

# 3. Compilation Flow

Recommended compilation order:

```text
Packages

Common Components

AHB-LITE Models

AHB-LITE Backend

Verification Components

Testbench
```

Typical workflow:

```text
Analyze

Elaborate

Run
```

Using:

```bash
ghdl -a
ghdl -e
ghdl -r
```

---

# 4. Analysis

Analyze all required source files.

Example:

```bash
ghdl -a --std=08 src/*.vhd
```

Purpose:

```text
Syntax Verification

Dependency Resolution

Library Creation
```

Analysis must complete successfully before elaboration.

---

# 5. Elaboration

Elaborate the simulation top-level.

Example:

```bash
ghdl -e --std=08 tb_cmd_ahb_lite
```

Purpose:

```text
Design Linking

Hierarchy Validation

Simulation Preparation
```

---

# 6. Simulation Execution

Run the simulation.

Example:

```bash
ghdl -r --std=08 tb_cmd_ahb_lite
```

Simulation should validate:

```text
READ

WRITE

CHECK

BURST Operations

FIFO Operations

WRAP Operations

Error Reporting

Timeout Handling
```

---

# 7. Waveform Generation

Generate waveform files for post-simulation inspection.

GHW format:

```bash
ghdl -r --std=08 tb_cmd_ahb_lite --wave=waves.ghw
```

VCD format:

```bash
ghdl -r --std=08 tb_cmd_ahb_lite --vcd=waves.vcd
```

Generated files may be opened using:

```text
GTKWave

Vivado Wave Viewer

VCD-Compatible Tools
```

---

# 8. Recommended Signals

Command interface:

```text
valid

ready

cmd
```

Response interface:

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

AHB-LITE interface:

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

# 9. Single Transfer Verification

Validate:

```text
READ

WRITE

CHECK
```

Verify:

```text
HADDR

HTRANS

HRDATA

HWDATA

rsp_valid

rsp_end_cmd
```

Expected HTRANS:

```text
NONSEQ
```

for each transaction.

---

# 10. BURST Verification

Commands:

```text
BURST_READ

BURST_WRITE

BURST_CHECK
```

Example address sequence:

```text
Addr0

Addr1

Addr2

Addr3
```

Expected HTRANS:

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

Beat Count

Transfer Ordering

Completion Behavior
```

---

# 11. FIFO Verification

Commands:

```text
FIFO_READ

FIFO_WRITE

FIFO_CHECK
```

Expected parser-generated address stream:

```text
A

A

A

A
```

Expected transfer pattern:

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

Response Correctness
```

FIFO semantics originate from the Parser.

---

# 12. WRAP Verification

Commands:

```text
WRAP_READ

WRAP_WRITE

WRAP_CHECK
```

Example address sequence:

```text
Addr0

Addr1

Addr2

Addr3

Wrap

Addr0
```

Expected HTRANS:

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

Command Completion
```

The backend must execute the supplied sequence without modification.

---

# 13. Wait-State Validation

The AHB-LITE backend supports wait states on every beat.

Example:

```text
Beat 0
HREADY = 1

Beat 1
HREADY = 0

Beat 1 Retry
HREADY = 1

Beat 2
HREADY = 0

Beat 2 Retry
HREADY = 1
```

Verify:

```text
Per-Beat Stall Handling

Transfer Recovery

Per-Beat Completion Tracking

Beat Tracking

Response Timing
```

---

# 14. HTRANS Verification

A key architectural characteristic is:

```text
Single Transfer

    NONSEQ
```

and:

```text
Multibeat Transfer

    NONSEQ
    SEQ
    SEQ
    SEQ
    ...
```

Verification should confirm:

```text
Correct First Beat

Correct Subsequent Beats

No Missing SEQ Transfers
```

---

# 15. Address Ownership Verification

The Parser owns all address progression.

Verify that the backend executes:

```text
Incrementing Sequences

FIFO Sequences

WRAP Sequences
```

exactly as received.

The backend must not generate additional addresses.

---

# 16. Timeout Validation

The backend includes a global timeout supervisor.

Recommended tests:

```text
Permanent HREADY Stall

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

# 17. Error Injection

Recommended error scenarios:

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

---

# 18. Regression Testing

A recommended regression suite should include:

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

Each regression run should validate:

```text
Protocol Compliance

Command Semantics

Response Consistency

Command Completion
```

---

# 19. Debug Recommendations

Recommended debug order:

```text
READ

WRITE

BURST

FIFO

WRAP

Timeout

Error Injection
```

First verify:

```text
HTRANS

HADDR

HREADY

HRESP

rsp_end_cmd
```

before inspecting internal implementation details.

---

# 20. Related Documentation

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

# 21. Summary

GHDL provides a fast and deterministic simulation environment for validating the DexterLab AHB-LITE backend.

Recommended verification includes:

```text
Single Transfers

BURST Operations

FIFO Operations

WRAP Operations

HTRANS Generation

Address Ownership Verification

Wait-State Handling

Timeout Detection

Error Reporting

Response Generation

Command Completion
```

Version 1.1.0 validates the parser-driven AHB-LITE execution model and ensures that supplied address sequences are executed without backend-generated address modification.

Together with waveform inspection and automated regression testing, GHDL provides complete validation coverage for the DexterLab AHB-LITE backend.

---

# End of Document
