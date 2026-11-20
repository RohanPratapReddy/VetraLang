# encoder layer

Known answers of the stage 0 instruction encoder (`platform/vdk/seed/src/encoder.inc`, data `encoder_tables.inc`).

- `cases.table`: `<driver input>|<expected bytes>`; the expected bytes are computed privately with GNU as + objdump by
  `platform/vdk/tools/gen_encoder_cases.sh` from `platform/vdk/tools/encoder_forms_*.table` (the same specification that generates
  the encoder data), driver input format in `seed/src/encoder_driver.inc`.
- `classes.table`: the construct emitter classes (`seed/src/emitter_forms.inc`), `platform/vdk/tools/gen_encoder_classes.sh`.
- `run.sh`: reproducibility of the generated data, all cases, all classes. `ENCODER_ORACLE=1 sh run.sh` also regenerates both tables with as.
- `decode.table`: forms GNU as encodes differently (flag `D`, EVEX `vmovq` store `d6`): the encoder bytes are disassembled and the text compared with the disassembly of GNU as's own encoding.
- decode.table also holds the MPX forms (flag M): the expected text is the Intel text of the instruction, compared with objdump's decoding of the encoder bytes.
