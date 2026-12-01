#ifndef __INSTRUCTION_H__
#define __INSTRUCTION_H__

#include "expr.h"
#include <stdint.h>

typedef enum _instr_format { REGISTER = 1, IMMEDIATE = 2, DIRECT = 3 } InstrType;

typedef struct _instr {
	char *mnemonic;
	uint16_t address; // 0x0000-0xFFFF valid address
	uint8_t opcode;
	Expr *operand;
	InstrType type;
} Instruction;

typedef struct _instruction_list {
	Instruction *items;
	unsigned int count;
	unsigned int capacity;
} InstructionList;

/**
 * @brief Emits a new instruction and adds it to the list of instructions.
 *
 * This function creates a new instruction with the provided parameters and adds it
 * to the instruction list. If the list is full, it expands the list before adding the
 * new instruction.
 *
 * @param list The instruction list to append to.
 * @param mnemonic The mnemonic of the instruction (e.g., MOV, ADD).
 * @param addr The address of the instruction.
 * @param op The opcode of the instruction.
 * @param arg The first operand of the instruction.
 * @param type The type of the instruction (REGISTER, IMMEDIATE, or DIRECT).
 *
 * @return A pointer to the newly emitted instruction, or NULL if allocation fails.
 */
Instruction *i_emit(InstructionList *list, const char *mnemonic, uint16_t addr, uint8_t op,
		    Expr *arg, InstrType type);

/**
 * @brief Frees all memory owned by the instruction list.
 *
 * @param list The instruction list to destroy.
 */
void i_destroy(InstructionList *list);

/**
 * @brief Prints all emitted instructions in a formatted table.
 *
 * This function iterates through the instruction list and prints each instruction's
 * mnemonic, address, opcode, operands, and type.
 */
void i_printInstructions(const InstructionList *list);

void i_generate_intel_hex(const InstructionList *list);

#endif
