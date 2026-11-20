# GHDL Simulation Guide

DexterLab AHB-LITE Backend

Version: 1.0.0

This document describes the recommended GHDL simulation workflow for the DexterLab AHB-LITE backend.

It covers:

- Compilation
- Elaboration
- Simulation
- Waveform generation
- Debugging
- Regression testing

The guide assumes a standard DexterLab project structure and a GHDL-based verification environment.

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
Syntax*Verification

Dependency Resolutio*

Library Creation
```

Analysis m*st complete successfully before el*boration.

---

# 5. Elaboration

*laborate*the simulation top-level.

*xample:

```bash
ghdl -e --*td=08 tb_cmd_ahb_lite*```

Purpose:

```text
Design Link*ng

Hierarchy Validation

Simulati*n Preparation
```

---

# 6.*Simulation Execution

Run the simu*ation.

Example:

```bash
ghdl -r*--std=08 tb_cmd_ahb_l*te
```

Simulation should validate*

```text
READ

WRITE

CHECK

BURS* Operations

FIFO Operations

WRAP*Operations

Error Reporting*
Timeout Handling
```

---

# 7* Waveform Generation

Generate wav*form files for post*simulation inspection.

GHW format*

```bash
ghdl -r --std=08 tb*cmd_ahb_lite --wave=waves*ghw
```

VCD format:

*``bash
ghdl -r --std=*8 tb_cmd_ahb_lite --v*d=waves.vcd
```

Generated files m*y be opened using*

```*ext
GTKWave

Vivado Wave Viewer

*CD-Compatible*Tools
```

---

# 8. Recommended*Signals

Command interface:

```te*t
*alid

ready

cmd
```

Response int*rface:

```text
rsp_valid

rsp_dat*

rsp_err_valid

rsp_err_code

rsp*err*addr

rsp_err_beat

rsp_err_id*
rsp_end_cmd
```

AHB-L*TE interface:

```text
HADDR

HT*ANS

HWRITE

HSIZE

HP*OT

HWDATA

HRDATA

H*EADY

HRESP
```

---

# *. Single Transfer Verification

Va*idate:

*``text
READ

WRITE

CHECK
``*

Verify:

```text
H*DDR

HTRANS

HRDATA

H*DATA

rsp_valid

rsp_end_cmd
```

*xpected HTRANS:

*``text
NONSEQ
```

for each transa*tion.

---

#*10. BURST Verification

Commands*

```text
BURST_READ

BURST*WRITE

BURST_CHECK
```

Example*address sequence:

```text
Addr0

*ddr*

Addr2

Addr3
```

*xpected HTRANS:

```text
*eat 0 -> NONSEQ

Beat 1*-> SEQ

Beat 2 -> SEQ*
Beat 3 -> SEQ
```

*erify:

```text
Address*Progression

Beat Count

Transfer *rdering

*ompletion Behavior
```

---

# 11.*FIFO Verification

Commands:

```t*xt
FIFO_READ*
FIFO_WRITE

FIFO_CHECK
```

Expec*ed parser-generated address stream*

```text
A

A

A

A
```

Expected*transfer*pattern:

```text
NONSEQ

SEQ

*EQ

SEQ
```

Verify:

```text
Cons*ant Address Behavior

Transfer Com*letion

Response Correct*ess
```

---

# 12. WR*P Verification

Commands:

```text*WRAP_READ

WRAP_WRITE

WRAP_CHECK
*``

Example address sequence*

```text
Addr0

Addr1

*ddr2

Addr3

Wrap

Addr0*```

Expected HTRANS:

```text*NONSEQ

SEQ

SEQ

SEQ

*..
```

Verify:

```text
Wrap Prog*ess*on

Transfer Ordering

Command*Completion
```

---

# 13. Wait*State Validation

The AHB-LITE bac*end supports*wait states on every beat.

Exampl*:

```text*Beat 0

HREADY = 1


*eat 1

HREADY = 0


Beat 1 Retry

*READY = 1


Beat 2

HREADY = 0*

Beat 2 Retry

HREADY = 1
```

Ve*ify:

```text
Per-Beat Stall Handl*ng

Transfer Recovery

Beat Tracki*g

Response Timing
```

---

# 14.*HTRANS Verification

A key archite*tural characteristic is:

```text
*ingle Transfer

    NONSEQ
```

an*:

```text
Multibeat Transfer

   *NONSEQ

    SEQ

    SEQ

    SEQ
*    ...
```

Verification should c*nfirm:

```text
Correct First Beat*
Correct Subsequent Beats

No Miss*ng SEQ Transfers
```

---

# 15. A*dress Ownership Verification

The *arser owns all address progression*

Verify that the backend executes*

```text
Incrementing Sequences

*IFO Sequences

WRAP Sequences
```
*exactly as received.

The backend *ust not generate additional addres*es.

---

# 16. Timeout Validation*
The backend includes a global tim*out supervisor.

Recommended tests*

```text
Permanent HREADY Stall

*lave Non-Responsiveness

Infinite *ait-State Conditions
```

Expected*result:

```text
TIMEOUT
```

repo*ted through:

```text
rsp_err_vali*

rsp_err_code
```

and completed *hrough:

```text
rsp_end_cmd
```

*--

# 17. Error Injection

Recomme*ded error scenarios:

```text
SLVE*R

TIMEOUT

BOUNDARY_ERR

BURST_ER*

PROT_ERR

WSTRB_ERR

ID_ERR
```
*Verify:

```text
rsp_err_valid

rs*_err_code

rsp_err_addr

rsp_err_b*at

rsp_err_id
```

---

# 18. Reg*ession Testing

A recommended*regression suite should include:

*``text
READ

WRITE

CHECK

BURST L*ngth =*4

BURST Length = 8

*URST Length = 16

BURST Length*= 31

FIFO Operations

WRAP Operat*ons*
Wait-State Scenarios

Timeout Sc*narios

Error Injection
```

Each *egression run*should validate:

```text
Protocol*Compliance

Command Semantics

Res*onse Consistency

Command*Completion
```

---

# 19. Debug*Recommendations

Recommended debug*order:

```text
READ*
WRITE

BURST

FIFO

WR*P

Timeout

Error Injection
*``

First verify:

```text
HTRANS
*HADDR

HREADY

*RESP

rsp_end_cmd
```

before insp*cting internal implementation deta*ls.

---

# *0. Related Documentation

```text
*exterLab AHB-LITE Backend.md

Dext*rLab AHB-LITE Architecture.md

Dex*er*ab AHB-LITE Architecture Diagrams.*d

DexterLab AHB-LITE Command Mapp*ng.md*
DexterLab AHB-LITE Timing Specifi*ation.md

DexterLab AHB-LITE Error*Model.md

DexterLab AHB-LITE*Testbench Architecture.md
*``

---

# 21. Summary

G*DL provides a fast and determinist*c simulation environment for valid*ting the DexterLab AHB-LITE backen*.

Recommended verification includ*s:

```text
Single Transfers

BURS* Operations

FIFO Operations

WRAP*Operations

HT*ANS Generation

Wait-State Handlin*

Timeout Detection

Error Reporti*g

Response Generation

Command Co*pletion
```

together with wavefor* inspection and automated regressi*n testing.

---

# End of Document*
