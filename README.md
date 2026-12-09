# Vending Machine Controller using SystemVerilog

A parameterizable Vending Machine Controller designed using synthesizable SystemVerilog and a strict two-block Finite State Machine (FSM) architecture. The project demonstrates sequential and combinational logic separation, transaction management, credit accumulation, item dispensing, cancellation, and refund handling.

The design is developed and verified using AMD Vivado, following a board-independent RTL design and verification workflow.

## 1. Project Overview

This project implements the control logic of a basic vending machine that accepts two types of coin inputs, maintains the accumulated credit, and determines when an item should be dispensed.

The controller supports:
- Configurable item price and coin denominations.
- Credit accumulation through coin inputs.
- Exact-payment detection.
- Overpayment detection and refund-state handling.
- Transaction cancellation and credit refund.
- Synchronous active-low reset.
- A four-state FSM implementation.
- Self-checking SystemVerilog verification.

The design follows a strict two-block FSM coding style using `always_ff` for sequential logic and `always_comb` for combinational logic.

## 2. FSM Architecture

The controller consists of four states:

| State | Description |
|---|---|
| `IDLE` | Waits for a coin input or cancellation. |
| `COLLECTING` | Accumulates credit until the item price is reached. |
| `DISPENSE` | Activates the item dispensing output. |
| `REFUND` | Outputs the accumulated refund amount and clears the transaction. |

### State Transition Overview

- `IDLE → COLLECTING`: A coin is inserted and the accumulated credit is below the item price.
- `IDLE → DISPENSE`: A coin immediately satisfies or exceeds the item price.
- `COLLECTING → COLLECTING`: Additional credit is inserted without reaching the item price.
- `COLLECTING → DISPENSE`: Accumulated credit reaches or exceeds the item price.
- `COLLECTING → REFUND`: The user cancels a transaction with accumulated credit.
- `DISPENSE → IDLE`: Exact payment has been received and the item has been dispensed.
- `DISPENSE → REFUND`: Overpayment has occurred.
- `REFUND → IDLE`: The refund cycle completes.

## 3. Two-Block SystemVerilog Implementation

### Block 1: Sequential Logic

Implemented using:

```systemverilog
always_ff @(posedge clk)
```

This block updates:
- The registered FSM state (`state_q`).
- The accumulated credit register (`credit_q`).

An active-low synchronous reset (`rst_n`) resets the controller to `IDLE` and clears the accumulated credit.

### Block 2: Combinational Logic

Implemented using:

```systemverilog
always_comb
```

This block determines:
- The next FSM state.
- The next credit value.
- Item dispensing control.
- Refund output.
- Current credit output.

Explicit default assignments are provided at the beginning of the combinational block to prevent unintended latch inference.

## 4. Configurable Parameters

| Parameter | Default Value | Purpose |
|---|---:|---|
| `ITEM_PRICE` | 15 | Required credit for the item |
| `COIN_A_VAL` | 5 | Value of coin A |
| `COIN_B_VAL` | 10 | Value of coin B |
| `CREDIT_WIDTH` | 6 | Width of the credit register |
| `CHANGE_WIDTH` | 6 | Width of the refund output |

## 5. Input and Output Ports

| Port | Direction | Description |
|---|---|---|
| `clk` | Input | System clock |
| `rst_n` | Input | Active-low synchronous reset |
| `coin_a` | Input | Coin A insertion pulse |
| `coin_b` | Input | Coin B insertion pulse |
| `cancel` | Input | Transaction cancellation |
| `dispense_item` | Output | Item dispensing control |
| `change_due` | Output | Refund amount |
| `credit_out` | Output | Current accumulated credit |

## 6. Verification Using SystemVerilog Testbench

A self-checking testbench was developed to validate the controller's functional behaviour.

The testbench generates its own clock and applies the necessary input sequences automatically.

### Test Scenarios

| Test | Scenario | Expected Behaviour |
|---|---|---|
| 1 | Reset | Controller returns to IDLE |
| 2 | Coin A insertion | Credit becomes 5 |
| 3 | Exact payment | 5 + 10 = 15; item is dispensed |
| 4 | Overpayment | 10 + 10 = 20; refund state is activated |
| 5 | Cancellation | Accumulated credit is returned |
| 6 | Repeated transaction | Controller successfully handles another transaction |

### Important Refund Behaviour

In the current RTL implementation, `change_due` outputs the full accumulated credit during the REFUND state. Consequently, the overpayment example reports 20 rather than the excess amount of 5.

If the intended specification requires returning only the excess amount after dispensing, the refund calculation and corresponding testbench expectation must be updated accordingly.

## 7. Development and Verification Environment

| Tool | Purpose |
|---|---|
| AMD Vivado 2024.1 | RTL development and synthesis |
| XSIM | Behavioral simulation |
| SystemVerilog | RTL and testbench implementation |
| FPGA target | `xc7k70tfbv676-1` |
| Hardware requirement | None |

This project follows a board-independent workflow. No physical FPGA board, bitstream generation, or external hardware interface is required for the demonstrated verification.

## 8. Verification Results

The supplied Vivado console log confirms:

- RTL elaboration completed successfully.
- 0 warnings, 0 critical warnings and 0 errors in the recorded RTL elaboration.
- SystemVerilog RTL and testbench compilation completed.
- All 13 self-checking testbench assertions passed.
- `ALL SELF-CHECKING TESTS PASSED (0 errors)` was displayed.
- `$finish` was called at 255 ns.

The log also contains an earlier transient `Spawn failed` message during compile-order updating. The subsequent simulation compiled and completed successfully.

Synthesis and implementation runs were subsequently launched. Their final completion status should be documented separately using the corresponding Vivado run reports.

## 9. Repository Structure

```text
vending-machine-fsm-sv/
│
├── rtl/
│   └── vending_machine.sv
│
├── tb/
│   └── tb_vending_machine.sv
│
├── docs/
│   ├── tcl_verification_log.txt
│   ├── elaborated_schematic.png
│   ├── implemented_device.png
│   └── verification_summary.md
│
└── README.md
```

### Directory Description

- `rtl/`: Synthesizable vending machine controller.
- `tb/`: Self-checking SystemVerilog testbench.
- `docs/`: Verification logs, design screenshots and supplementary engineering documentation.

## 10. Running the Project

1. Open AMD Vivado.
2. Create an RTL project.
3. Add `rtl/vending_machine.sv` under Design Sources.
4. Add `tb/tb_vending_machine.sv` under Simulation Sources.
5. Set `vending_machine_ctrl` as the synthesis top.
6. Set `tb_vending_machine_ctrl` as the simulation top.
7. Run RTL elaboration.
8. Run Behavioral Simulation.
9. Verify the PASS messages and `$finish` in the Tcl Console.
10. Run synthesis and inspect the utilization report.

The testbench generates its own clock, reset and transaction sequences. Manual input forcing is not required.

## 11. Learning Outcomes

Through this project, the following concepts were explored:

- Finite State Machine design and state transitions.
- Sequential versus combinational logic.
- SystemVerilog `always_ff` and `always_comb`.
- Parameterizable RTL architecture.
- Credit accumulation and arithmetic operations.
- Synchronous reset implementation.
- Self-checking testbench development.
- Behavioral simulation and RTL elaboration.
- FPGA synthesis workflow using Vivado.

## 12. Future Improvements

- Refine the overpayment calculation to return only excess credit.
- Add additional coin denominations.
- Implement input validation and simultaneous coin handling policies.
- Introduce more extensive corner-case testing.
- Compare alternative FSM state encodings.
- Analyse post-synthesis resource utilization.

---

**Project Category:** Digital Design | RTL Development | Design Verification  
**HDL:** SystemVerilog  
**Development Tool:** AMD Vivado 2024.1  
**Simulation:** XSIM
