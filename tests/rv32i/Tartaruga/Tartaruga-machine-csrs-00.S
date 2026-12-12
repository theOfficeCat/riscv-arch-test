// SPDX-License-Identifier: Apache-2.0
// Machine CSRs outside the generated Zicsr tests, which exercise mepc.

##### START_TEST_CONFIG #####
# REQUIRED_EXTENSIONS: ['I', 'Zicsr', 'Sm']
# params:
#   MXLEN: 32
# MARCH: rv32i_zicsr
##### END_TEST_CONFIG #####

#define SIGUPD_COUNT 12
#include "riscv_arch_test.h"

RVTEST_BEGIN
scratch_test:
  li t1, 0x13572468
  csrw mscratch, t1
  csrrwi t1, mscratch, 31
  RVTEST_SIGUPD(x2, x5, x4, t1, scratch_test, scratch_str)
  csrr t1, mscratch
  RVTEST_SIGUPD(x2, x5, x4, t1, scratch_test, scratch_str)

direct_vector:
  LA(t1, direct_vector)
  csrw mtvec, t1
  ori t1, t1, 1
  csrw mtvec, t1               // Unsupported vectored mode leaves mtvec intact.
  csrr t1, mtvec
  LA(t2, direct_vector)
  sub t1, t1, t2
  RVTEST_SIGUPD(x2, x5, x4, t1, direct_vector, mtvec_str)

cause_and_value:
  csrwi mcause, 7
  csrr t1, mcause
  RVTEST_SIGUPD(x2, x5, x4, t1, cause_and_value, mcause_str)
  li t1, 0x87654321
  csrw mtval, t1
  csrr t1, mtval
  RVTEST_SIGUPD(x2, x5, x4, t1, cause_and_value, mtval_str)

machine_status:
  li t1, -1
  csrw mstatus, t1
  csrw mstatush, t1
  csrr t1, mstatus
  RVTEST_SIGUPD(x2, x5, x4, t1, machine_status, mstatus_str)
  csrr t1, mstatush
  RVTEST_SIGUPD(x2, x5, x4, t1, machine_status, mstatush_str)

fixed_registers:
  csrw misa, x0
  csrr t1, misa
  RVTEST_SIGUPD(x2, x5, x4, t1, fixed_registers, misa_str)
  li t1, -1
  csrw mie, t1
  csrw mip, t1
  csrr t1, mie
  RVTEST_SIGUPD(x2, x5, x4, t1, fixed_registers, mie_str)
  csrr t1, mip
  RVTEST_SIGUPD(x2, x5, x4, t1, fixed_registers, mip_str)
  csrr t1, mconfigptr
  RVTEST_SIGUPD(x2, x5, x4, t1, fixed_registers, mconfigptr_str)

wait_instruction:
  wfi
  csrr t1, mhartid
  RVTEST_SIGUPD(x2, x5, x4, t1, wait_instruction, wfi_str)
RVTEST_CODE_END

RVTEST_DATA_BEGIN
scratch_str:    .asciz "mscratch register and immediate writes"
mtvec_str:      .asciz "mtvec retains its direct vector"
mcause_str:     .asciz "mcause software write"
mtval_str:      .asciz "mtval software write"
mstatus_str:    .asciz "mstatus machine-only WARL bits"
mstatush_str:   .asciz "mstatush hardwired bits"
misa_str:       .asciz "misa hardwired ISA"
mie_str:        .asciz "mie with no interrupts"
mip_str:        .asciz "mip with no interrupts"
mconfigptr_str: .asciz "mconfigptr"
wfi_str:        .asciz "WFI resumes in M-mode"
RVTEST_DATA_END
RVTEST_SIG_SETUP
