# Multicycle MIPS Processor (VHDL)

This repository contains **core RTL modules** from a larger multicycle **MIPS processor** implemented entirely in **VHDL**.  
The design follows a classic **controller + datapath** architecture and supports memory-mapped I/O, branching, jumping, and multi-cycle execution.

> ⚠️ This repo is intentionally **partial** and intended for portfolio/resume demonstration. Some support files and test infrastructure are omitted.

---

## Project Overview

The processor implements a multicycle MIPS-style CPU with:
- A finite-state machine controller
- A fully modular datapath
- Memory and I/O abstraction
- Support for R-type, I-type, load/store, branch, jump, and jump-and-link instructions

---

## Included Modules

### Controller
- FSM-based control unit
- Decodes opcodes and generates all datapath control signals
- Handles instruction fetch, decode, execute, memory access, write-back, branching, and jumps

### Datapath
- Register file, ALU, HI/LO registers, PC logic
- Multiplexed operand selection and result routing
- Sign extension, shifting, and jump address generation
- Integrated branch and jump resolution

### Memory Module (`mem_mod`)
- Unified memory and memory-mapped I/O
- Supports RAM, input ports, and output ports
- Address-based device selection and safe read/write behavior

---

## Key Concepts Demonstrated

- Multicycle CPU design
- FSM-based control logic
- RTL datapath construction
- Memory-mapped I/O
- Modular and reusable VHDL components
- Instruction decoding and execution sequencing

---

## Tools & Technologies

- **Language:** VHDL
- **Architecture:** Multicycle MIPS
- **Design Style:** Structural + behavioral RTL
- **Focus:** Digital design, CPU architecture, control/datapath separation

---

## Author

**Tyla Hart**  
Computer Engineering — Digital Systems & RTL Design

---

## License

Provided for **educational and portfolio demonstration purposes only**.
