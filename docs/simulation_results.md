# Simulation and verification status

## Prepared testbenches

- `tb_fan_controller.v`: negative and below-threshold temperatures plus each
  requested threshold boundary (30, 35, 40, and 45 C).
- `tb_pwm_generator.v`: reset and 0, 25, 50, 75, and 100 percent duty cycles
  over a short ten-clock PWM period.
- `tb_temperature_converter.v`: positive, fractional, negative, and negative
  fractional raw ADT7420 values, including values between -1 and 0 C.
- `tb_temperature_reader.v`: I2C register pointer/address sequence, two-byte
  data read, ACKs, and an injected address NACK using a behavioral bus mock.
- `tb_top_module.v`: manual switch control and all five LED bar levels with
  the sensor bus left without a responding sensor.

## Execution status

These testbenches have **not been executed** in the current environment:
Vivado, XSim, Icarus Verilog, and Verilator were not available. No simulation
pass is claimed. Run each testbench in Vivado's simulator on a machine with
Vivado installed, or compile the required source files and one testbench with
a compatible Verilog simulator.

## Items to verify on the board

- Confirm the ADT7420's address straps match the default `7'h48`; the address
  is configurable through the `SENSOR_ADDRESS` top-level parameter.
- Confirm sensor transactions succeed and the green/red RGB status behaves
  as expected.
- Confirm display glyph readability and scan brightness on the physical
  revision of the board.
- PWM is routed to the blue RGB LED, not a fan connector. There is no physical
  fan or external motor driver in this project.
