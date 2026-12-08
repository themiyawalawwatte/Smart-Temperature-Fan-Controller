# FPGA Smart Temperature Fan Controller

This project reads the Nexys A7-100T onboard ADT7420 temperature sensor in
AUTO mode, maps temperature to a fan percentage, and produces a 1 kHz PWM
signal. No physical fan or extra hardware is required: the 16 user LEDs show
the requested speed as a bar, the seven-segment display alternates between
temperature and percentage, and the blue RGB LED is driven by the PWM signal.

## Board controls

- `SW[0] = 0`: AUTO mode; use the ADT7420 sensor.
- `SW[0] = 1`: MANUAL mode; use `SW[7:1]` as an unsigned temperature from
  0 through 127 degrees Celsius. Manual control does not depend on I2C.
- `CPU_RESETN`: active-low board reset button.
- `LED[15:0]`: proportional fan-speed bar.
- Red RGB LED: sensor communication error in AUTO mode.
- Green RGB LED: at least one valid sensor sample has been received in AUTO.
- Blue RGB LED (`FAN_PWM`): the generated PWM output.
- Seven-segment display: alternates once per second between Celsius and
  `Pxxx` fan percentage. It shows whole degrees; the converter retains
  fractional temperature internally.

| Temperature | Requested speed |
|---|---:|
| Below 30 C | 0% |
| 30 C to below 35 C | 25% |
| 35 C to below 40 C | 50% |
| 40 C to below 45 C | 75% |
| 45 C and above | 100% |

Thresholds are parameters in [fan_controller.v](src/fan_controller.v).

## Vivado setup

1. Create a Vivado project for `XC7A100T-1CSG324C`.
2. Add every Verilog file in `src/` as a design source and set `top_module` as
   the top module.
3. Add [Nexys_A7_100T.xdc](constraints/Nexys_A7_100T.xdc) as a constraints
   source.
4. Run synthesis and implementation, then program the Nexys A7-100T.
5. To simulate, add the files in `sim/` as simulation sources and select a
   testbench module (see [simulation_results.md](docs/simulation_results.md)).

The pin locations and 100 MHz clock timing in the XDC were transcribed from
Digilent's
[Nexys-A7-100T-Master.xdc](https://github.com/Digilent/digilent-xdc/blob/master/Nexys-A7-100T-Master.xdc).
The sensor I2C address is a parameter defaulting to `7'h48`; if the board
returns NACK, verify the ADT7420 address straps against the schematic and
override `SENSOR_ADDRESS` in `top_module`.

The ADT7420 powers up in continuous-conversion mode and the reader polls
register `0x00` every 500 ms. The I2C master uses open-drain signaling on both
bus lines and releases a line to represent logic 1.

## Source layout

- `src/`: synthesizable Verilog modules.
- `sim/`: focused self-checking testbenches and an ADT7420 I2C mock.
- `constraints/`: board pin and clock constraints.
- `docs/`: architecture, module guide, and validation status.
