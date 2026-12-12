/* SPDX-License-Identifier: Apache-2.0 */
OUTPUT_ARCH(riscv)
ENTRY(rvtest_entry_point)

MEMORY
{
  ram (rwx) : ORIGIN = 0x10000, LENGTH = 0x1000000
}

SECTIONS
{
  .text.init ORIGIN(ram) : { *(.text.init) } > ram
  .text.rvtest : { *(.text.rvtest) *(.text.rvtest.*) } > ram
  .data ALIGN(0x4000) : { *(.data) *(.data.*) *(.rodata) *(.rodata.*) } > ram
  .tohost : { *(.tohost) } > ram
  .text.rvmodel ALIGN(0x1000) : { *(.text.rvmodel) *(.text.rvmodel.*) *(.text) *(.text.*) } > ram
  _end = .;
}
