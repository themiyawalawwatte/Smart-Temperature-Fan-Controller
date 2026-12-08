# Module guide

- **`top_module`** — Connects board switches, reset, LEDs, display, sensor bus,
  controller, and PWM. `SW[0]` selects MANUAL when high; `SW[7:1]` supplies its
  temperature.
- **`i2c_master`** — Performs a 16-bit register read over I2C. It sends START,
  address/write, register pointer, repeated START, address/read, receives two
  bytes, ACKs the first byte, NACKs the second, and sends STOP. SDA and SCL
  are open-drain. It reports `done` and `ack_error`.
- **`temperature_reader`** — Starts an I2C read of ADT7420 register `0x00`
  every configured interval. It holds the most recent good raw sample and
  exposes valid/error status. No initialization write is needed for the
  sensor's default continuous-conversion mode.
- **`temperature_converter`** — Interprets the signed 16-bit ADT7420 word.
  One Celsius degree is 128 raw counts. It reports signed whole Celsius,
  fractional sixteenths, and sign separately so negative fractions near zero
  are not lost.
- **`input_selector`** — Selects sensor measurements or the switch-provided
  manual temperature. MANUAL mode is independent of sensor communication.
- **`fan_controller`** — Applies the five demonstration temperature bands and
  outputs 0, 25, 50, 75, or 100 percent.
- **`pwm_generator`** — Converts the requested percentage to a PWM duty cycle.
  The clock and PWM rates are parameters; defaults are 100 MHz and 1 kHz.
- **`led_controller`** — Lights up to 16 ordinary LEDs as a proportional
  speed bar.
- **`seven_segment`** — Multiplexes the active-low eight-digit display. The
  four left digits alternate between whole Celsius and `Pxxx` speed; the
  remaining four digits stay blank.

`clock_divider.v` is intentionally omitted: all timing is implemented using
clock enables on the board clock.
