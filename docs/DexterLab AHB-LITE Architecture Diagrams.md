# DexterLab AHB-LITE Architecture Diagrams

Version: 1.1.0

This document provides ASCII diagrams illustrating the internal structure and data flow of the DexterLab AHB-LITE backend.

It complements:

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md
```

The AHB-LITE backend translates DexterLab commands into protocol-compliant AHB-LITE transactions while preserving standard DexterLab command semantics.

Version 1.1.0 reflects the current parser-driven AHB-LITE architecture and standardized multibeat transaction execution model.

Unlike the AHB-FULL backend, the AHB-LITE backend does not implement HBURST-based burst classification and does not generate address sequences internally.

---

# 1. Top-Level Architecture

```text
+------------------------------------------------------------------+
|                        AHB-LITE Backend                          |
+------------------------------------------------------------------+
|                                                                  |
|  +-------------------+                                           |
|  | Command Decode    |                                           |
|  +-------------------+                                           |
|            |                                                     |
|            v                                                     |
|  +-------------------+                                           |
|  | Command           |                                           |
|  | Validation        |                                           |
|  +-------------------+                                           |
|            |                                                     |
|            v                                                     |
|  +-------------------+                                           |
|  | Transaction       |                                           |
|  | Controller        |                                           |
|  +-------------------+                                           |
|            |                                                     |
|            v                                                     |
|  +-------------------+                                           |
|  | AHB-LITE          |                                           |
|  | Protocol Engine   |                                           |
|  +-------------------+                                           |
|            |                                                     |
|            v                                                     |
|  +-------------------+                                           |
|  | Response Handler  |                                           |
|  +-------------------+                                           |
|                                                                  |
+------------------------------------------------------------------+
```

---

# 2. Backend Position in the DexterLab Architecture

```text
Parser / Master
        |
        v
     Arbiter
        |
        v
 +-------------------+
 | AHB-LITE Backend  |
 +-------------------+
        |
        v
    AHB-LITE Bus
```

The backend performs:

```text
Protocol Translation

Transaction Execution

Timeout Handling

Response Aggregation

Command Completion

Defensive Validation
```

Address progression remains the responsibility of the Parser.

---

# 3. Command Processing Flow

```text
Incoming Command
        |
        v
Command Decode
        |
        v
Command Validation
        |
        v
Transaction Execution
        |
        v
AHB-LITE Transfer
        |
        v
Response Aggregation
        |
        v
rsp_end_cmd
```

---

# 4. Address Ownership

Unlike AHB-FULL, the backend does not generate address sequences internally.

```text
Parser
    |
    +--> Incrementing Sequence

    +--> FIFO Sequence

    +--> WRAP Sequence
    |
    v
AHB-LITE Backend
```

The backend executes the sequence exactly as received.

The backend never modifies parser-generated address progression.

---

# 5. Single Transfer Flow

Example:

```text
READ

WRITE

CHECK
```

Execution:

```text
Command
    |
    v
NONSEQ
    |
    v
Response
    |
    v
rsp_end_cmd
```

---

# 6. Multibeat Transfer Flow

Applicable to:

```text
BURST_READ

BURST_WRITE

BURST_CHECK
```

Execution:

```text
Parser Address Sequence
          |
          v

NONSEQ

SEQ

SEQ

SEQ

...
          |
          v
Response Aggregation
          |
          v
rsp_end_cmd
```

Parser-Controlled Address Progression

---

# 7. FIFO Command Flow

Example:

```text
FIFO_WRITE
```

Parser-generated addresses:

```text
A

A

A

A
```

Execution:

```text
NONSEQ

SEQ

SEQ

SEQ
```

The backend preserves FIFO semantics without locally generating addresses.

---

# 8. WRAP Command Flow

Example:

```text
WRAP_READ
```

Parser-generated sequence:

```text
Addr0

Addr1

Addr2

Addr3

Wrap

Addr0
```

Execution:

```text
NONSEQ

SEQ

SEQ

SEQ

...
```

The backend executes the supplied wrap sequence without modification.

---

# 9. HTRANS Generation

All multibeat commands use standard AHB-LITE sequencing.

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

operations.

---

# 10. Wait-State Handling

Wait states may occur on any beat.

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
```

Each beat is accepted independently.

The backend advances only after successful completion of the current beat.

---

# 11. Timeout Supervision

```text
Transaction Start
        |
        v
Timeout Counter
        |
        +----> Transfer Accepted
        |             |
        |             v
        |        Counter Update
        |
        +----> Limit Reached
                      |
                      v
                  TIMEOUT
```

The timeout mechanism monitors all transfer types.

Timeout supervision follows transfer-completion progress throughout multibeat execution.

---

# 12. Response Architecture

```text
AHB-LITE Response
        |
        v
Error Decoder
        |
        v
Response Formatter
        |
        v
Response Handler
```

Generated outputs include:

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

# 13. Defensive Validation

The backend performs defensive validation independently from the Parser.

```text
Parser
    |
    +--> Semantic Validation
    |
    v
Backend
    |
    +--> Defensive Validation
```

This allows safe operation with:

```text
Custom VHDL Masters

Interrupt Handlers

Hardware FSMs

Application-Specific Controllers
```

The backend validates received command information but does not alter parser-generated address sequences.

---

# 14. Read Path

```text
Command
    |
    v
Transaction Controller
    |
    v
AHB-LITE Read Engine
    |
    v
HRDATA Capture
    |
    v
Response Handler
```

---

# 15. Write Path

```text
Command
    |
    v
Transaction Controller
    |
    v
AHB-LITE Write Engine
    |
    v
HWDATA Transfer
    |
    v
Response Handler
```

---

# 16. Error Handling Flow

```text
Validation Error
        |
        v
Error Classification
        |
        v
Response Generation
        |
        v
rsp_err_valid
        |
        v
rsp_end_cmd
```

The completion architecture remains identical to all DexterLab backends.

---

# 17. Related Documentation

```text
DexterLab AHB-LITE Backend.md

DexterLab AHB-LITE Architecture.md

DexterLab AHB-LITE Command Mapping.md

DexterLab AHB-LITE Timing Specification.md

DexterLab AHB-LITE Error Model.md

DexterLab AHB-LITE Integration Guide.md
```

---

# 18. Summary

These diagrams illustrate the AHB-LITE backend architecture including:

```text
Command Decode

Command Validation

Transaction Execution

Parser-Generated Address Progression

Defensive Validation

Wait-State Handling

Timeout Supervision

Response Aggregation

Command Completion
```

while preserving compatibility with the complete DexterLab command architecture and protocol-compliant AHB-LITE operation.

Version 1.1.0 preserves the parser-driven execution model used throughout the AHB-LITE backend architecture.

---

# End of Document
