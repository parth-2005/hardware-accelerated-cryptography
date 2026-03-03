# Hardware-Accelerated Cryptography Coprocessor

## 📌 Project Overview

The Hardware-Accelerated Cryptography Coprocessor is an FPGA-based digital design providing high-performance, hardware-level execution of cryptographic primitives. It integrates custom RTL implementations of AES-128 (Advanced Encryption Standard) and SHA-256 (Secure Hash Algorithm) engines into a unified coprocessor framework.

Designed with system integration in mind, the coprocessor uses a 64-bit AXI4-Stream (AXIS) interface for rapid data ingress and egress. It relies on stream routing sideband signals (`tdest`) to decode operational opcodes, allowing a host processor (such as a Zynq ARM core, MicroBlaze, or PCIe DMA) to dynamically switch between loading keys, encrypting data, and generating secure hashes.

## ✨ Key Features

- **Unified Top-Level Architecture:** A single `crypto_coprocessor` module manages data buffering, state machines, and routing to the underlying cryptographic engines.
- **AXI4-Stream Interface:** Industry-standard 64-bit handshaking (`tdata`, `tvalid`, `tready`, `tdest`) for seamless integration into Xilinx/AMD block designs.
- **AES-128 Core:**
  - 128-bit plaintext block size.
  - 128-bit key size with on-the-fly key expansion.
  - SubBytes, ShiftRows, MixColumns, and AddRoundKey transformations.
  - 10-cycle/round latency execution loop.
- **SHA-256 Core:**
  - 512-bit message block processing.
  - 256-bit output hash.
  - 64-round compression function executing in hardware.
- **FPGA Proven:** Includes synthesis constraints (`.xdc`) targeting a 100 MHz system clock, alongside a generated Design Checkpoint (`.dcp`).

## 🏛️ System Architecture

### 1) Coprocessor State Machine (`crypto_coprocessor.v`)

The top-level module acts as an AXI4-Stream slave to receive commands/data and an AXI4-Stream master to return results.

It operates across four main states:

- **IDLE:** Waits for incoming `s_axis_tvalid`. Decodes the target operation from `s_axis_tdest`.
- **LOAD_DATA:** Buffers incoming 64-bit beats into an internal register array (`data_buffer`).
- **EXECUTE:** Triggers the respective cryptographic engine (`aes_start` or `sha_start`) and waits for the done signal.
- **WRITE_OUT:** Streams the resulting ciphertext or hash back across the 64-bit `m_axis_tdata` bus.

### 2) AES-128 Subsystem

The AES module (`aes_128_core.v`) consists of standard FIPS 197 components:

- `aes_sbox`: A purely combinational LUT implementing the Rijndael S-box byte substitution. Instantiated 16 times for parallel 128-bit substitution.
- `aes_shift_rows`: Combinational byte routing logic.
- `aes_mix_columns`: Galois Field $GF(2^8)$ matrix multiplication, operating on 32-bit columns.
- `aes_key_expansion`: Computes the next round key combinationally using S-Box and Rcon parameters, allowing the core to avoid storing the entire key schedule in memory.

### 3) SHA-256 Subsystem

The SHA-256 module (`sha256_core.v`) implements FIPS 180-4:

- **Message Schedule (`w` array):** Shift registers dynamically compute message schedule words ($W_t$) for rounds 16–63.
- **Compression Engine:** Calculates `T1` and `T2` values combining `Ch`, `Maj`, state registers (`a`–`h`), and standard constants (`k_t`).
- **State Updates:** A 64-tick state machine iteratively updates the internal hash state before finalizing the addition of the initial hash values (`H0`–`H7`).

## 🔌 I/O Interfaces and Protocol

### Port Map

| Signal Name     | Width | Direction | Description                              |
|----------------|------:|-----------|------------------------------------------|
| `clk`          | 1     | Input     | System Clock (Constrained to 100 MHz)    |
| `rst_n`        | 1     | Input     | Active-Low Asynchronous Reset             |
| `s_axis_tdata` | 64    | Input     | AXI-Stream Slave Data In                  |
| `s_axis_tdest` | 3     | Input     | AXI-Stream Slave Routing / Opcode         |
| `s_axis_tvalid`| 1     | Input     | AXI-Stream Slave Valid                    |
| `s_axis_tready`| 1     | Output    | AXI-Stream Slave Ready                    |
| `m_axis_tdata` | 64    | Output    | AXI-Stream Master Data Out                |
| `m_axis_tvalid`| 1     | Output    | AXI-Stream Master Valid                   |
| `m_axis_tready`| 1     | Input     | AXI-Stream Master Ready                   |

### Supported Opcodes (`s_axis_tdest`)

Transactions are initiated by holding an opcode on `s_axis_tdest` alongside incoming data beats.

| Opcode  | Name            | Required Input Beats | Result Output Beats | Description |
|---------|-----------------|---------------------:|--------------------:|-------------|
| `3'b001`| LOAD AES KEY    | 2                    | 0                   | Loads the 128-bit AES key. Beat 0 = LSBs `[63:0]`, Beat 1 = MSBs `[127:64]`. No output response is generated. |
| `3'b011`| EXECUTE AES     | 2                    | 2                   | Encrypts 128 bits of data using the previously loaded key. Returns 128-bit ciphertext across 2 beats. |
| `3'b010`| EXECUTE SHA-256 | 8                    | 4                   | Hashes a 512-bit message block. Returns a 256-bit hash across 4 beats. |

**Endianness Note:** Data is packed sequentially. Beat 0 populates `data_buffer[0]` (the lower 64 bits of the resulting vector), and Beat `N` populates `data_buffer[N]` (the upper bits).

## 📂 Repository Structure

```text
Hardware-Accelerated-Cryptography.srcs/
├── README.md
├── constrs_1/
│   └── new/
│       └── crypto_constraints.xdc
├── sim_1/
│   └── new/
│       ├── tb_aes_128.v
│       ├── tb_crypto_coprocessor.v
│       └── tb_sha256.v
├── sources_1/
│   └── new/
│       ├── aes_128_core.v
│       ├── aes_key_expansion.v
│       ├── aes_mix_columns.v
│       ├── aes_sbox.v
│       ├── aes_shift_rows.v
│       ├── crypto_coprocessor.v
│       └── sha256_core.v
└── utils_1/
    └── imports/
        └── synth_1/
            └── crypto_coprocessor.dcp
```

## 🧪 Simulation and Testing

The repository contains three testbenches using Known Answer Tests (KATs) to verify cryptographic correctness against standard vectors.

### `tb_aes_128.v`

Validates core AES functionality:

- **Key:** `2B7E151628AED2A6ABF7158809CF4F3C`
- **Plaintext:** `6BC1BEE22E409F96E93D7E117393172A`
- **Expected Ciphertext:** `3AD77BB40D7A3660A89ECAF32466EF97`

### `tb_sha256.v`

Validates the 64-round hash engine:

- **Message:** `abc` (padded to 512 bits: `616263800...0018`)
- **Expected Hash:** `BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD`

### `tb_crypto_coprocessor.v`

System-level testbench mimicking an AXI-Stream master:

- Transmits beats over `s_axis_tdata` using simulated AXI handshakes.
- Verifies state machine transitions between `LOAD_DATA`, `EXECUTE`, and `WRITE_OUT`.

To run simulations, add the source and simulation files to your EDA tool (Vivado, ModelSim, or Verilator) and run the respective testbench module.

## 🛠️ Implementation and Constraints

The project includes a Xilinx Design Constraints (`.xdc`) file targeting a standard 3.3V FPGA environment (e.g., Nexys A7, Basys 3, or similar Artix-7/Spartan-7 boards).

- **Clock Setup:** The system is constrained to a 10.00 ns period (100 MHz).
- **I/O Standards:** All AXI-Stream ports are constrained to `LVCMOS33`.
- **Checkpoint:** A pre-synthesized `crypto_coprocessor.dcp` is included, allowing rapid integration into higher-level block designs without recompiling low-level LUTs.

## 🚀 Future Enhancements

- **AES Decryption:** Expand the AES core with `InvSubBytes`, `InvShiftRows`, and `InvMixColumns` for bidirectional communication.
- **Block Cipher Modes:** Implement CBC, CTR, or GCM modes wrapping the AES core.
- **Message Padding in Hardware:** Move SHA-256 padding logic (`100...00` + length append) into hardware so software can stream unaligned raw byte data.
- **AXI4-Lite Control Register:** Add a secondary AXI-Lite interface for status flags, error reporting, and interrupts.
