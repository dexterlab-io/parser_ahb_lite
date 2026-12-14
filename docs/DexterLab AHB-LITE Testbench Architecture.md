# DexterLab AHB-LITE Testbench Architecture

Version: 1.1.0

This document describes the verification architecture used for the DexterLab AHB-LITE backend.

The testbench validates both AHB-LITE protocol compliance and compliance with the DexterLab command architecture.

The verification environment supports:

```text
Single Transfers

BURST Operations

FIFO Operations

WRAP Operations

Wait-State Handling

Timeout Detection

Error Handling

Response Verification
```

and is intended to support both development and regression testing.

Version 1.1.0 reflects the current parser-driven AHB-LITE execution architecture and its standardized multibeat transfer model.

---

# 1. Verification Objectives

The verification environment is designed to validate:

```text
Protocol Compliance

HTRANS Generation

Address Sequencing

Parser/Backend Ownership Verification

Response Generation

Timeout Supervision

Command Completion

Error Reporting
```

All tests verify both:

```text
Bus-Level Behavior

DexterLab Command Semantics
```

---

# 2. Testbench Architecture

The verification environment is organized around the following components:

```text
Command Generator

Backend Under Test

AHB-LITE Slave Model

Memory Model

Monitors

Scoreboard

Response Checker
```

Top-level architecture:

```text
+--------------------------------------------------+
|                 Testbench                         |
+--------------------------------------------------+
|                                                  |
|  Command Generator                               |
|          |                                       |
|          v                                       |
|  +----------------------+                        |
|  |  AHB-LITE Backend    |                        |
|  +----------------------+                        |
|          |                                       |
|          v                                       |
|  +----------------------+                        |
|  | AHB-LITE Slave Model |                        |
|  +----------------------+                        |
|          |                                       |
|          v                                       |
|      Memory Model                               |
|                                                  |
|  Monitor / Scoreboard / Checkers                |
|                                                  |
+--------------------------------------------------+
```

---

# 3. Backend Under Test

The DUT is:

```text
cmd_ahb_lite
```

Interfaces under verification:

```text
valid

ready

cmd

rsp_in

rsp_out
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

# 4. Command Generator

The Command Generator creates DexterLab transactions.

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

Responsibilities:

```text
Command Creation

Command Injection

Parser-Style Address Generation

Length Configuration

Expected Result Generation
```

---

# 5. AHB-LITE Slave Model

The slave model provides a controllable AHB-LITE target.

Supported features:

```text
Read Transactions

Write Transactions

Wait-State Insertion

Error Injection

Protocol Response Generation
```

The model allows deterministic reproduction of corner cases.

---

# 6. Memory Model

The memory model provides storage for transactions.

Responsibilities:

```text
Read Data Storage

Write Data Storage

Address Decoding

Reference Data Generation
```

Supported access patterns:

```text
Single Accesses

Incrementing Sequences

FIFO Sequences

WRAP Sequences
```

---

# 7. Monitor Architecture

Monitors observe all visible behavior.

Observed interfaces:

```text
Command Interface

Response Interface

AHB-LITE Interface
```

Collected information:

```text
Command Type

Address

Beat Index

Transfer Type

Response Data

Error Conditions
```

The monitors operate passively and do not influence execution.

---

# 8. Scoreboard

The scoreboard compares expected and observed behavior.

Responsibilities:

```text
Address Verification

Address Ownership Verification

Data Verification

Response Verification

Error Verification

Completion Verification
```

The scoreboard verifies both protocol execution and DexterLab command semantics.

---

# 9. Response Checker

The response checker validates the DexterLab response architecture.

Validated outputs:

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

The checker ensures consistency between command execution and reported results.

---

# 10. Single Transfer Verification

The first verification stage validates:

```text
READ

WRITE

CHECK
```

Verification includes:

```text
Address Phase

Data Phase

Response Phase

Command Completion
```

Expected HTRANS:

```text
NONSEQ
```

---

# 11. BURST Verification

Commands:

```text
BURST_READ

BURST_WRITE

BURST_CHECK
```

The Parser supplies the complete address sequence.

Example:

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

Validation includes:

```text
Transfer Ordering

Address Progression

Parser Ownership Verification

Beat Count

Completion Timing
```

---

# 12. FIFO Verification

Commands:

```text
FIFO_READ

FIFO_WRITE

FIFO_CHECK
```

FIFO semantics originate from the Parser.

Example sequence:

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

Verification includes:

```text
Constant Address Behavior

Transfer Completion

Response Correctness
```

---

# 13. WRAP Verification

Commands:

```text
WRAP_READ

WRAP_WRITE

WRAP_CHECK
```

The Parser supplies the wrap sequence.

The backend must execute the supplied sequence without modification.

Example:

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

Validation includes:

```text
Address Wrapping

Response Generation

Beat Tracking
```

---

# 14. Wait-State Verification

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

Validation includes:

```text
Per-Beat Progress Tracking

Per-Beat Retry Handling

Per-Beat Completion Tracking

Transfer Recovery
```

---

# 15. Timeout Verification

The backend implements a global timeout supervisor.

The testbench should generate:

```text
Permanent HREADY Stall

Slave Not Responding

Infinite Wait-State Conditions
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

# 16. Error Injection

The slave model supports deterministic error generation.

Recommended tests:

```text
SLVERR

TIMEOUT

BOUNDARY_ERR

BURST_ERR

PROT_ERR

WSTRB_ERR
```

Validate:

```text
rsp_err_valid

rsp_err_code

rsp_err_addr

rsp_err_beat

rsp_err_id
```

---

# 17. HTRANS Verification

The AHB-LITE backend derives transaction classification exclusively through HTRANS.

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

Correct Subsequent Beats

No Missing SEQ Transfers
```

---

# 18. Address Ownership Verification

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

exactly as supplied by the Parser.

No local address generation should occur.

---

# 19. Regression Suite

The regression suite should include:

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

Slave Errors

Timeout Conditions
```

Every regression run should validate both:

```text
Protocol Compliance

Command Semantics
```

---

# 20. Waveform Recommendations

Recommended command signals:

```text
valid

ready

cmd
```

Response signals:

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

AHB-LITE signals:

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

Internal debug signals (optional):

```text
FSM State

Beat Counter

Timeout Counter

Current Address

Current Command
```

---

# 21. Related Documentation

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture.md

DexterLab AHB-LITE Architecture Diagrams.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md

DexterLab AHB-LITE Error Model.md

DexterLab AHB-LITE Integration Guide.md
```

---

# 22. Summary

The AHB-LITE verification environment validates:

```text
Command Processing

HTRANS Sequencing

Parser-Generated Address Progression

Parser/Backend Ownership Verification

BURST Operations

FIFO Operations

WRAP Operations

Wait-State Handling

Timeout Detection

Error Reporting

Response Generation

Command Completion
```

and provides a deterministic framework for regression testing and protocol validation of the DexterLab AHB-LITE backend.

Version 1.1.0 validates the parser-driven AHB-LITE execution model and ensures that supplied address sequences are executed without backend-generated address modification.

---

# End of Document
