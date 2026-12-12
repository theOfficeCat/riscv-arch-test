// SPDX-License-Identifier: Apache-2.0
// Tartaruga machine-mode checks using the ACT signature and self-check flow.

##### START_TEST_CONFIG #####
# REQUIRED_EXTENSIONS: ['I', 'Zicsr', 'Sm']
# params:
#   MXLEN: 32
# MARCH: rv32i_zicsr
##### END_TEST_CONFIG #####

#define SIGUPD_COUNT 85
#include "riscv_arch_test.h"

// Each trap contributes mcause, mepc relative to the expected PC, mtval, and
// the MIE/MPIE stack. The handler resumes at the label in s2.
.macro expect_trap fault, resume
  LA(s1, \fault)
  LA(s2, \resume)
.endm

RVTEST_BEGIN
  LA(t1, trap_handler)
  csrw mtvec, t1
  csrsi mstatus, 8
  LA(s3, scratch_word)
  li s4, 17
  li t1, 23
  expect_trap ecall_site, after_ecall
  sw t1, 0(s3)                 // This older store must survive the redirect.
ecall_site:
  ecall
  sw x0, 0(s3)                 // This younger store must be discarded.
after_ecall:
  csrr t1, mstatus
  andi t1, t1, 0x88
  RVTEST_SIGUPD(x2, x5, x4, t1, after_ecall, return_status_str)
  lw t1, 0(s3)
  RVTEST_SIGUPD(x2, x5, x4, t1, after_ecall, older_store_str)

  expect_trap ebreak_site, after_ebreak
ebreak_site:
  ebreak
after_ebreak:
  expect_trap illegal_site, after_illegal
illegal_site:
  .word 0xffffffff
after_illegal:
  expect_trap absent_csr_site, after_absent_csr
absent_csr_site:
  csrr s4, 0x7ff
after_absent_csr:
  RVTEST_SIGUPD(x2, x5, x4, s4, absent_csr_site, unchanged_rd_str)

  expect_trap readonly_site, after_readonly
readonly_site:
  csrw mhartid, x0
after_readonly:
  // A read with a zero set/clear mask is legal even on a read-only CSR.
  csrrs t1, mhartid, x0
  RVTEST_SIGUPD(x2, x5, x4, t1, after_readonly, readonly_read_str)

  expect_trap load_misaligned, after_load_misaligned
load_misaligned:
  lw s4, 1(s3)
after_load_misaligned:
  expect_trap store_misaligned, after_store_misaligned
store_misaligned:
  sw x0, 2(s3)
after_store_misaligned:
  lw t1, 0(s3)
  RVTEST_SIGUPD(x2, x5, x4, t1, store_misaligned, older_store_str)

  LA(s6, subword_word)
  // Each subword load immediately follows a word store to the same word.
  LI(t1, 0x80f17f01)
  sw t1, 0(s6)
  lb t2, 3(s6)
  RVTEST_SIGUPD(x2, x5, x4, t2, after_store_misaligned, forwarded_load_str)
  LI(t1, 0x915a7e02)
  sw t1, 0(s6)
  lbu t2, 3(s6)
  RVTEST_SIGUPD(x2, x5, x4, t2, after_store_misaligned, forwarded_load_str)
  LI(t1, 0x83244c03)
  sw t1, 0(s6)
  lh t2, 2(s6)
  RVTEST_SIGUPD(x2, x5, x4, t2, after_store_misaligned, forwarded_load_str)
  LI(t1, 0x95465b04)
  sw t1, 0(s6)
  lhu t2, 2(s6)
  RVTEST_SIGUPD(x2, x5, x4, t2, after_store_misaligned, forwarded_load_str)

  expect_trap lh_misaligned, after_lh_misaligned
lh_misaligned:
  lh s4, 1(s6)
after_lh_misaligned:
  expect_trap lhu_misaligned, after_lhu_misaligned
lhu_misaligned:
  lhu s4, 3(s6)
after_lhu_misaligned:
  RVTEST_SIGUPD(x2, x5, x4, s4, lhu_misaligned, unchanged_rd_str)

  LA(s6, subword_store_word)
  LI(t1, 0xaa)
  sb t1, 1(s6)
  lw t2, 0(s6)
  RVTEST_SIGUPD(x2, x5, x4, t2, after_lhu_misaligned, partial_store_str)
  LI(t1, 0xbbcc)
  sh t1, 2(s6)
  lw t2, 0(s6)
  RVTEST_SIGUPD(x2, x5, x4, t2, after_lhu_misaligned, partial_store_str)

  LI(t1, 0x76543210)
  LI(t2, 0x9876)
  LI(t3, 0xfe)
  sw t1, 0(s6)
  sh t2, 2(s6)
  sb t3, 2(s6)
  lw t4, 0(s6)
  RVTEST_SIGUPD(x2, x5, x4, t4, after_lhu_misaligned, overlap_store_str)
  // Read a conflicting line, then check the write-through data after refill.
  lw t4, 256(s6)
  lw t4, 0(s6)
  RVTEST_SIGUPD(x2, x5, x4, t4, after_lhu_misaligned, overlap_store_str)
  lw t4, 4(s6)
  RVTEST_SIGUPD(x2, x5, x4, t4, after_lhu_misaligned, partial_store_str)

  expect_trap sh_misaligned, after_sh_misaligned
sh_misaligned:
  sh x0, 3(s6)
after_sh_misaligned:
  lw t4, 0(s6)
  RVTEST_SIGUPD(x2, x5, x4, t4, sh_misaligned, partial_store_str)

  li s5, 0x60000000
  expect_trap sb_unmapped, after_sb_unmapped
sb_unmapped:
  sb x0, 1(s5)                 // Odd byte address: access fault, not misalignment.
after_sb_unmapped:
  expect_trap lb_unmapped, after_lb_unmapped
lb_unmapped:
  lb s4, 1(s5)                 // Odd byte address: access fault, not misalignment.
after_lb_unmapped:
  expect_trap load_unmapped, after_load_unmapped
load_unmapped:
  lw s4, 0(s5)
after_load_unmapped:
  expect_trap store_unmapped, after_store_unmapped
store_unmapped:
  sw x0, 0(s5)
after_store_unmapped:
  LA(t1, after_jump_misaligned)
  expect_trap jump_misaligned, after_jump_misaligned
jump_misaligned:
  jalr s4, 3(t1)               // Clear bit 0, then trap on bit 1.
after_jump_misaligned:
  RVTEST_SIGUPD(x2, x5, x4, s4, jump_misaligned, unchanged_rd_str)

  expect_trap branch_misaligned, after_branch_misaligned
  bne x0, x0, after_branch_misaligned+2  // Not taken; no exception.
branch_misaligned:
  beq x0, x0, after_branch_misaligned+2
after_branch_misaligned:
  mv s1, s5
  LA(s2, after_fetch_unmapped)
  jr s5
after_fetch_unmapped:
  j test_done

  .balign 4
trap_handler:
  csrr t1, mcause
  RVTEST_SIGUPD(x2, x5, x4, t1, trap_handler, mcause_str)
  csrr t1, mepc
  sub t1, t1, s1
  RVTEST_SIGUPD(x2, x5, x4, t1, trap_handler, mepc_str)
  csrr t1, mtval
  RVTEST_SIGUPD(x2, x5, x4, t1, trap_handler, mtval_str)
  csrr t1, mstatus
  andi t1, t1, 0x88
  RVTEST_SIGUPD(x2, x5, x4, t1, trap_handler, trap_status_str)
  csrw mepc, s2
  mret

test_done:
RVTEST_CODE_END

RVTEST_DATA_BEGIN
  .balign 4
scratch_word:    .word 0
subword_word:    .word 0
return_status_str: .asciz "MIE/MPIE after mret"
older_store_str:   .asciz "older committed store survives"
forwarded_load_str: .asciz "subword load after a word store"
partial_store_str: .asciz "subword store preserves neighboring bytes"
overlap_store_str: .asciz "newest overlapping store supplies each byte"
unchanged_rd_str:  .asciz "faulting instruction leaves rd unchanged"
readonly_read_str: .asciz "zero-mask read of mhartid"
mcause_str:        .asciz "trap mcause"
mepc_str:          .asciz "trap mepc minus expected PC"
mtval_str:         .asciz "trap mtval"
trap_status_str:   .asciz "MIE/MPIE on trap entry"
  .balign 256
subword_store_word: .word 0x11223344, 0x55667788
  .balign 256
  .word 0
RVTEST_DATA_END
RVTEST_SIG_SETUP
