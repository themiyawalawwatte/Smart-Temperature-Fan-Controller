# System architecture

## Data path

```text
Nexys A7 clock/reset
        |
        +--> temperature_reader --> i2c_master --> TMP_SCL / TMP_SDA
        |           |
        |           +--> temperature_converter --> Celsius + fraction/sign
        |                                           |
switches --> input_selector -----------------------+
                                                    |
                          fan_controller --> fan percentage
                                  |          |             |
                           pwm_generator  led_controller  seven_segment
                                  |          |             |
                             FAN_PWM      LED[15:0]      AN/CA..CG/DP
```

`temperature_reader` polls ADT7420 temperature register `0x00` at a 500 ms
interval. The standard register-read operation writes the register pointer,
issues a repeated START, and receives the two data bytes. The sensor is left
in its power-on continuous-conversion configuration.

The ADT7420 word is signed and left-aligned in 13-bit mode. A degree Celsius
corresponds to 128 counts in the 16-bit word. `temperature_converter` outputs
signed whole degrees, a 0-to-15 fraction in sixteenths, and an independent
negative flag (needed for values between -1 and 0 C). Fan thresholds use the
whole-degree output. The seven-segment display presents whole degrees.

## Modes and indicators

`SW[0]` selects the source. In AUTO, the system uses the latest successful
sensor sample. A missing or failed sensor does not prevent MANUAL mode:
`SW[7:1]` directly provides an unsigned 0-to-127 C demonstration value.
Before the first valid AUTO sample, the reset value is 0 C and the requested
fan speed is 0%.

The 16 ordinary LEDs light as a left-to-right proportional bar. The display
scans all eight digits and alternates once per second between a temperature
view (`C 25`, `-10C`) and a speed view (`P 25`, `P100`). Red and green RGB
channels report sensor error and valid data in AUTO. The blue channel is the
PWM output; `FAN_PWM` is the same logical signal mapped to that LED pin.

## Timing and electrical behavior

The system uses only the 100 MHz board clock. I2C, PWM, display scanning, and
polling use counters/clock enables rather than separately generated clocks.
The default PWM period is 100,000 clocks (1 kHz); the I2C bus default is
100 kHz. Reset is synchronous and active high internally, driven from the
board's active-low `CPU_RESETN` input.

`i2c_master` drives SCL and SDA low or releases them to high impedance; it
never actively drives a logic high. The board's I2C pull-ups provide the high
level. The XDC assigns the verified TMP_SCL and TMP_SDA pins from Digilent's
master XDC.
