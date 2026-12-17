# Synchronous FIFO: Design Specification

## 1. Overview
A parameterized, single-clock, first-in first-out buffer. Words are read out in the same order they were written.

## 2. Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| `WIDTH`   | 8       | Number of bits in each entry |
| `DEPTH`   | 8       | Number of entries the FIFO can hold. Must be a power of 2. |

## 3. Ports

| Port    | Direction | Width       | Description |
|---------|-----------|-------------|-------------|
| `clk`   | Input     | 1           | Clock. All logic updates on the rising edge. |
| `rstn`  | Input     | 1           | Asynchronous active-low reset |
| `wr_en` | Input     | 1           | Write request |
| `din`   | Input     | `WIDTH`     | Word to be written |
| `rd_en` | Input     | 1           | Read request |
| `dout`  | Output    | `WIDTH`     | Word being read |
| `full`  | Output    | 1           | High when there is no room for more data |
| `empty` | Output    | 1           | High when there is no data to read |

## 4. Reset
- **Type:** Asynchronous assert, synchronous release (handled by a reset synchronizer outside the FIFO).
- **Polarity:** Active low (`rstn`). During power-on, the supply rails ramp up from 0 V, so the system naturally stays in reset until the voltage is high enough to release it.
- **State after reset:**
  - Read and write pointers are cleared to **0**
  - `empty = 1`, `full = 0`

## 5. Read/Write Timing
- **Write:** When `wr_en = 1` and `full = 0`, `din` is stored on the next rising clock edge.
- **Read:** When `rd_en = 1` and `empty = 0`, the oldest word appears on `dout` after the next rising clock edge.
- **Idle:** `dout` holds its last value when `rd_en = 0`.

## 6. Corner Cases
An ignored request does nothing: the pointers do not move, memory is not changed, and `dout` keeps its value. The FIFO does **not** remember the request. The writer or reader must check `full`/`empty` and try again.

| Condition | `wr_en` | `rd_en` | Behavior |
|-----------|---------|---------|----------|
| Full      | 1       | 0       | Write is **ignored** |
| Empty     | 0       | 1       | Read is **ignored** |
| Empty     | 1       | 1       | Write happens, read is **ignored** |
| Full      | 1       | 1       | Read happens, write is **ignored** |
| Neither   | 1       | 1       | **Both** happen. Count stays the same. |