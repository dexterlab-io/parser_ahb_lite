# DexterLab AHB-LITE Error Model

Version: 1.1.0

This document defines the error model implemented by the DexterLab AHB-LITE backend.

The backend translates protocol failures, timeout conditions, validation failures, execution failures, and slave-side failures into the standardized DexterLab response architecture.

Error information is reported through:

```text
t_rsp_in
```

using:

```text
rsp_err_valid
rsp_err_code

rsp_err_addr
rsp_err_beat
rsp_err_id

rsp_end_cmd
```

The objective is to provide deterministic, traceable, and backend-independent error reporting.

Version 1.1.0 preserves the parser-driven execution architecture of the AHB-LITE backend while maintaining deterministic error reporting across all supported command types.

---

# 1. Architecture Context

The AHB-LITE backend operates within the standard DexterLab architecture:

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

Error detection may originate from:

```text
Command Validation

Transaction Execution

Address Sequence Validation

Protocol Execution

Slave Responses

Timeout Detection
```

All detected failures are translated into the standard DexterLab error model.

---

# 1.1 Parser Validation and Backend Validation

The DexterLab Parser performs semantic validation before commands are delivered to the backend.

The backend validates the received address sequence but does not modify parser-generated address progression.

Typical Parser-side validation includes:

```text
Command Validation

Burst Validation

FIFO Validation

WRAP Validation

4KB Boundary Validation

Address Progression Validation
```

However, the backend does not assume commands always originate from the Parser.

Commands may also originate from:

```text
Custom VHDL Masters

Interrupt Handlers

Event-Driven State Machines

Application-Specific Controllers
```

Therefore, the backend performs additional defensive validation.

Examples include:

```text
Alignment Validation

Boundary Validation

Burst Validation

WRAP Validation

Protocol Validation
```

This guarantees safe operation independently of the command source.

---

# 2. Error Reporting Interface

Errors are published using:

```text
rsp_err_valid
```

Additional metadata may include:

```text
rsp_err_code

rsp_err_addr

rsp_err_beat

rsp_err_id
```

---

## rsp_err_code

Identifies the error category.

Supported categories include:

```text
SLVERR

TIMEOUT

BOUNDARY_ERR

BURST_ERR

PROT_ERR

ID_ERR

WSTRB_ERR
```

---

## rsp_err_addr

Address associated with the detected failure.

---

## rsp_err_beat

Beat number associated with the failure.

Particularly useful for:

```text
BURST Operations

FIFO Operations

WRAP Operations

Multibeat Transfers
```

---

## rsp_err_id

Command identifier associated with the failing transaction.

Used for command correlation and error tracking.

---

# 3. Error Categories

The backend supports the standard DexterLab error model.

```text
OKAY

SLVERR

TIMEOUT

BOUNDARY_ERR

BURST_ERR

PROT_ERR

ID_ERR

WSTRB_ERR
```

Definitions remain compatible with other DexterLab backend implementations.

---

# 4. Alignment Errors

Alignment violations occur when the supplied command violates AHB-LITE access rules.

Examples:

```text
Misaligned Address

Invalid Access Size

Address/Size Mismatch
```

Detection point:

```text
Command Validation

Transaction Preparation
```

Reported as:

```text
PROT_ERR
```

---

# 5. Burst Errors

Burst-related failures detected by backend validation.

Examples:

```text
Illegal Command Length

Invalid Multibeat Parameters

Unsupported Command Configuration

Malformed Address Sequence
```

Detection point:

```text
Command Validation

Transfer Validation
```

Reported as:

```text
BURST_ERR
```

---

# 6. Boundary Errors

Boundary-related violations.

Examples:

```text
Address Range Violation

Illegal Boundary Crossing

Invalid Address Progression

Out-of-Range Access

Parser/Backend Address Sequence Mismatch
```

Detection point:

```text
Boundary Validation

Transaction Validation
```

Reported as:

```text
BOUNDARY_ERR
```

Additional information may include:

```text
rsp_err_addr

rsp_err_beat
```

---

# 7. FIFO Execution Errors

FIFO commands may generate failures if FIFO semantics become invalid.

Examples:

```text
Malformed FIFO Sequence

Invalid FIFO Parameters

Unsupported FIFO Configuration
```

Reported as:

```text
BURST_ERR

or

PROT_ERR
```

depending on the detected condition.

---

# 8. WRAP Execution Errors

WRAP commands may generate failures if wrap semantics become invalid.

Examples:

```text
Invalid WRAP Sequence

Invalid WRAP Boundary

Malformed WRAP Progression

Unsupported WRAP Parameters
```

Detection point:

```text
Validation Logic

Transaction Validation
```

Reported as:

```text
BOUNDARY_ERR

or

BURST_ERR
```

depending on the detected condition.

---

# 9. WSTRB Errors

Partial-write operations may generate write-strobe related failures.

Examples:

```text
Invalid WSTRB Configuration

Unsupported Write Mask

Illegal Partial Write Operation
```

Detection point:

```text
Write Validation Logic

Write Execution Path
```

Reported as:

```text
WSTRB_ERR
```

---

# 10. Timeout Errors

Timeouts occur when a transaction fails to complete within the configured timeout window.

Examples:

```text
Permanent Wait State

Slave Not Responding

Infinite Stall Condition

Transfer Deadlock

Multibeat Progress Stalled
```

Detection point:

```text
Timeout Supervisor
```

Reported as:

```text
TIMEOUT
```

Additional information may include:

```text
rsp_err_addr

rsp_err_beat
```

---

# 11. Slave Errors

AHB-LITE slave-side failures.

Because AHB-LITE provides:

```text
HRESP
```

with a single-bit response model, slave failures are reported through:

```text
SLVERR
```

Examples:

```text
Slave Error Response

Illegal Slave Completion

Access Failure Reported By Slave
```

Detection point:

```text
HRESP Monitoring
```

Reported as:

```text
SLVERR
```

---

# 12. Protocol Errors

Protocol consistency failures detected by the backend.

Examples:

```text
Unexpected FSM Transition

Invalid Transfer State

Illegal Execution Flow

Transaction Corruption

Protocol Consistency Failure
```

Detection point:

```text
Protocol Engine

Transaction Controller
```

Reported as:

```text
PROT_ERR
```

---

# 13. ID Errors

Identifier-related failures.

Examples:

```text
Invalid Command ID

Unexpected Response ID

Response Correlation Failure

Tracking Failure
```

Reported as:

```text
ID_ERR
```

---

# 14. Error Response Generation

Error reporting follows a deterministic flow.

```text
Error Detection
        |
        v
Error Classification
        |
        v
Response Formatting
        |
        v
Error Publication
```

Published information may include:

```text
rsp_err_valid

rsp_err_code

rsp_err_addr

rsp_err_beat

rsp_err_id
```

---

# 15. Error Completion Model

Errors do not bypass standard command completion.

Flow:

```text
Error Detected
        |
        v
Error Response Generated
        |
        v
rsp_err_valid
        |
        v
rsp_end_cmd
```

The command is not complete until:

```text
rsp_end_cmd
```

has been generated.

---

# 16. Error Priority

When multiple failures are detected, the backend reports a single deterministic error condition.

---

# 17. Error Source Classification

Errors may originate from different layers.

---

## Command Validation Layer

Examples:

```text
Invalid Parameters

Illegal Command Configuration

Unsupported Combinations
```

---

## Parser Layer

Examples:

```text
Boundary Violations

Malformed Address Progression

Invalid WRAP Generation
```

Typically prevented before reaching the backend.

---

## Backend Layer

Examples:

```text
BURST_ERR

BOUNDARY_ERR

TIMEOUT

PROT_ERR

WSTRB_ERR

Address Sequence Validation
```

Generated internally by the backend.

---

## Slave Layer

Examples:

```text
SLVERR
```

Generated externally and propagated by the backend.

---

# 18. Related Documentation

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture.md

DexterLab AHB-LITE Architecture Diagrams.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md

DexterLab AHB-LITE Integration Guide.md
```

---

# 19. Summary

The AHB-LITE backend provides deterministic and protocol-aware error reporting for:

```text
Slave Errors

Timeout Conditions

Boundary Violations

Address Sequence Validation Failures

Burst Validation Failures

WRAP Validation Failures

Protocol Violations

WSTRB Errors

ID Correlation Failures
```

All failures are reported through the standard DexterLab response architecture:

```text
rsp_err_valid

rsp_err_code

rsp_err_addr

rsp_err_beat

rsp_err_id

rsp_end_cmd
```

ensuring consistent behavior across the complete DexterLab ecosystem.

Version 1.1.0 preserves the parser-driven AHB-LITE execution model while providing deterministic, protocol-aware error reporting across the complete DexterLab command architecture.

---

# End of Document
