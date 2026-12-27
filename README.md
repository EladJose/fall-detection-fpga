# Real-Time Fall Detection on FPGA

Final B.Sc. project in Electrical and Electronics Engineering, Lev Academic Center (JCT).
**Elad Asbag and Yossi Brim.** Written in VHDL for the Digilent Nexys A7 (Artix-7 XC7A100T), Vivado 2025.1.

An OV7670 camera streams live video into the FPGA. The design measures motion in 48 image regions, runs a state machine that looks for the pattern of a fall, and shows the video on a VGA monitor with a coloured frame around each region.

## How it works

1. **Camera setup** - the camera registers are written over SCCB (I2C) by `ov7670_configuration`.
2. **Capture** - `ov7670_capture` brings the camera signals into the 100 MHz domain through two flip-flops, converts RGB565 to RGB444, writes the frame buffer and sums the green channel per region (8 x 6 regions of 80 x 80 pixels).
3. **Motion** - about once every 30 frames `top` compares each region with its previous sum, one region per clock, and marks it green, yellow or red.
4. **Decision** - a Moore FSM looks for motion in the upper half, then in the lower half, then stillness: `IDLE -> DETECTED_UPPER -> DETECTED_LOWER -> ALARM`.
5. **Display** - `vga_controller` reads the dual-port BRAM at 25 MHz and draws 640 x 480 video with the region frames. In alarm, the outer frames turn red and LED 0 lights.

## Main result

The first version compared all 48 regions in parallel and used about 85% of the LUTs. Processing one region per clock brought this down to **10.9%** (6,909 of 63,400) and cut synthesis from over an hour to about two minutes.

## Who did what

- **Elad Asbag** - processing of the captured pixels, 48-region grid, motion detection, fall-detection FSM and the LUT reduction
- **Yossi Brim** - frame memory architecture, and verification in simulation and on the board with ILA
- **Together** - VGA display, clock-domain crossing and integration

Yossi's repository, with the development history and board constraints: [yosiBrim/fall-detection-fpga](https://github.com/yosiBrim/fall-detection-fpga)

## Files

- `rtl/` - design sources, top level is `top.vhd`
- `tb/` - testbenches
- `sim/` - GHDL script and simulation models
- `ip/create_ip.tcl` - creates the two Vivado IP cores

## Simulation

Run `bash sim/run.sh` (needs GHDL). It feeds synthetic frames through the capture, motion and FSM logic and checks that the alarm rises. Camera setup and Xilinx IP are replaced by simple models.

## Status and limits

- Proof of concept, not a medical or safety device.
- Capture now holds each frame's region sums before clearing them. This fix was checked in simulation and still needs a run on the board.
- Region brightness is a simple measure: lighting changes can look like motion.

## Credits

- `i2c_master.vhd` - Scott Larson, DigiKey, with changes by Andreas Kleimann
- Camera register list in `common_pkg.vhd` - based on [FPGA_OV7670_Camera_Interface](https://github.com/AngeloJacobo/FPGA_OV7670_Camera_Interface) by Angelo Jacobo, MIT licence, see `THIRD_PARTY.md`
