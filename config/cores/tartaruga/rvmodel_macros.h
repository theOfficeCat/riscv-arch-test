// SPDX-License-Identifier: BSD-3-Clause
#ifndef _RVMODEL_MACROS_H
#define _RVMODEL_MACROS_H

// The simulator starts in M-mode. Tests that need a trap handler install it.
#define RVMODEL_BOOT_TO_MMODE
#define RVMODEL_DATA_SECTION
// The detailed report requires subword loads and stores.
#define RVMODEL_RV32_BASIC_FAILURE_REPORT

#define RVMODEL_HALT_PASS \
  LI_FIXED_LEN(t0, 0x40000000); \
  LI_FIXED_LEN(t1, 1); \
  sw t1, 0(t0);

#define RVMODEL_HALT_FAIL \
  LI_FIXED_LEN(t0, 0x40000000); \
  LI_FIXED_LEN(t1, 2); \
  sw t1, 0(t0);

// Extract each byte from an aligned word; the core has no byte-load instruction.
#define RVMODEL_IO_WRITE_STR(_R1, _R2, _R3, _STR_PTR) \
  LI_FIXED_LEN(_R3, 0x40000004); \
1: \
  andi _R1, _STR_PTR, -4; \
  lw _R1, 0(_R1); \
  andi _R2, _STR_PTR, 3; \
  slli _R2, _R2, 3; \
  srl _R1, _R1, _R2; \
  andi _R1, _R1, 255; \
  beqz _R1, 2f; \
  sw _R1, 0(_R3); \
  addi _STR_PTR, _STR_PTR, 1; \
  j 1b; \
2:

#endif
