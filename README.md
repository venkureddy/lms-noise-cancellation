# Adaptive Noise Cancellation: Algorithm Study and LMS in Verilog

A MATLAB comparison of LMS, NLMS and RLS for two-input noise cancellation, and a 16-tap fixed-point LMS filter written in Verilog and verified in simulation.

## How it works
The filter receives a noisy signal `d` (signal + filtered noise) and a reference noise `x`. It estimates the noise in `d` from `x` and subtracts it. The error `e` is the cleaned signal.

## Repository structure
| Path | Contents |
|---|---|
| `matlab/anc_study.m` | LMS, NLMS and RLS comparison |
| `matlab/audio_test.m` | NLMS on a recorded choir clip with simulated noise |
| `matlab/fixed_point_lms.m` | Fixed-point LMS and word-length study |
| `rtl/lms_filter.v` | 16-tap sequential LMS filter |
| `tb/tb_lms_filter.v` | Self-checking testbench |
| `vectors/` | Input and expected output samples |
| `results/` | Waveforms and plots |

## How to run
- **MATLAB:** run the scripts from inside `matlab/`.
- **Verilog:** run `make sim` from the project root (requires Make and Icarus Verilog).
- **Waveforms:** `gtkwave results/lms.vcd`

## Hardware design
- Data format Q1.15, weights Q1.23, step size 2^-4.
- One multiply per clock, controlled by an FSM: multiply-accumulate, error, weight update.
- 34 clocks per sample (load 1, MAC 16, error 1, update 16).

## Results
All results are from simulation. Comparison tables are from a single random run

### SNR improvement vs input SNR (16 taps)
| Input SNR (dB) | LMS | NLMS | RLS |
|---|---|---|---|
| -10 | 23.7 | 25.5 | 31.3 |
| -5 | 18.7 | 19.7 | 25.7 |
| 0 | 12.9 | 13.8 | 19.8 |
| 5 | 8.5 | 9.8 | 14.8 |
| 10 | 4.5 | 6.5 | 12.8 |

### Output SNR vs filter length (0 dB input SNR)
| Taps | LMS | NLMS | RLS |
|---|---|---|---|
| 2 | 11.7 | 6.4 | 12.0 |
| 4 | 19.6 | 13.0 | 23.6 |
| 8 | 18.2 | 16.2 | 26.4 |
| 16 | 14.7 | 16.4 | 21.8 |
| 32 | 11.5 | 16.9 | 19.6 |
| 64 | 7.9 | 17.1 | 16.3 |

With these settings, RLS performs best up to 32 taps, at a higher computational cost. Very short filters cannot model the noise path, while long filters add adaptation noise to LMS and RLS.

### Fixed-point word length (LMS)
| Word length | Output SNR (dB) |
|---|---|
| 8-bit | 14.86 |
| 12-bit | 14.58 |
| 16-bit | 14.55 |

### Synthesis
Synthesised with Yosys 0.33 to generic logic gates:

| Item | Count |
|---|---|
| Flip-flops | 761 |
| Combinational cells | 7,179 |
| Multipliers (before gate mapping) | 2 |

Yosys reported no check errors. A zero-delay gate-level simulation of the synthesised netlist matches all 4000 reference samples. Full log: `results/yosys.log`.

### RTL verification
The testbench compares the Verilog output with the reference vectors sample by sample (4000 samples, 16-bit).

![State machine timing](results/waveform_timing.png)

![Output settling as the filter adapts](results/waveform_output.png)

## Limitations
- Synthesised to generic gates only;
- Assumes a separate noise reference that does not contain the wanted signal.
- Results depend on the chosen step sizes, forgetting factor and simulated noise path.

