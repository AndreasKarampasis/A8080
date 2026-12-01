#include "instruction.h"

#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define EXPAND_SIZE 1024

/**
 * @brief Expands the instruction list when it reaches capacity.
 *
 * @return true on success, false if memory allocation fails.
 */
static bool
i_expand(InstructionList *list)
{
	size_t new_capacity = list->capacity + EXPAND_SIZE;
	Instruction *items = realloc(list->items, new_capacity * sizeof(*items));
	if (items == NULL) {
		return false;
	}

	list->items = items;
	list->capacity = new_capacity;
	return true;
}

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
Instruction *
i_emit(InstructionList *list, const char *mnemonic, uint16_t addr, uint8_t op, Expr *arg,
       InstrType type)
{
	if (list->count == list->capacity && !i_expand(list)) {
		return NULL;
	}

	char *mnemonic_copy = strdup(mnemonic);
	if (mnemonic_copy == NULL) {
		return NULL;
	}

	Instruction *i = list->items + list->count++;
	i->mnemonic = mnemonic_copy;
	i->address = addr;
	i->opcode = op;
	i->operand = arg;
	i->type = type;
	return i;
}

void
i_destroy(InstructionList *list)
{
	for (unsigned int i = 0; i < list->count; ++i) {
		free(list->items[i].mnemonic);
		expr_destroy(list->items[i].operand);
	}

	free(list->items);
	list->items = NULL;
	list->count = 0;
	list->capacity = 0;
}

/**
 * @brief Prints all emitted instructions in a formatted table.
 *
 * This function iterates through the instruction list and prints each instruction's
 * mnemonic, address, opcode, operands, and type.
 */
void
i_printInstructions(const InstructionList *list)
{
	if (list->count == 0) {
		printf("No instructions to print.\n");
		return;
	}

	printf("+----------------+---------+--------+----------+------------+\n");
	printf("| Mnemonic       | Address | Opcode | Operand  | Type       |\n");
	printf("+----------------+---------+--------+----------+------------+\n");

	for (unsigned int i = 0; i < list->count; ++i) {
		Instruction *instr = &list->items[i];

		// Determine the operand value based on its type
		char operand_str[16]; // Buffer to hold operand as a string
		if (instr->operand) {
			if (instr->operand->type == NUM_CONST) {
				snprintf(operand_str, sizeof(operand_str), "0x%04X",
					 instr->operand->number_const);
			} else if (instr->operand->type == STRING_CONST &&
				   instr->operand->str_const) {
				snprintf(operand_str, sizeof(operand_str), "\"%s\"",
					 instr->operand->str_const);
			}
		} else {
			snprintf(operand_str, sizeof(operand_str), "N/A");
		}

		// Print each instruction in formatted form
		printf("| %-14s | 0x%04X  |  0x%02X  | %-8s | %-10s |\n", instr->mnemonic,
		       instr->address, instr->opcode, operand_str,
		       (instr->type == REGISTER)    ? "REGISTER"
		       : (instr->type == IMMEDIATE) ? "IMMEDIATE"
						    : "DIRECT");
	}

	printf("+----------------+---------+--------+----------+------------+\n");
}

void
i_generate_intel_hex(const InstructionList *list)
{
#define MAX_DATA_BUFFER_LENGTH 2
	uint8_t data_buffer[MAX_DATA_BUFFER_LENGTH] = {0};
	size_t index = 0;
	for (size_t i = 0; i < list->count; ++i) {
		Instruction *instr = &list->items[i];
		data_buffer[index] = instr->opcode;
		index++;
		uint16_t address = 0;
		if (index >= MAX_DATA_BUFFER_LENGTH) {
			printf(":10%04X", address);
			for (size_t j = 0; j < index; ++j) {
				printf("%02X", data_buffer[j]);
			}
			index = 0;
		}
		// fprintf(stdout, ":%02X%04X01\n", instr->type, instr->address);
	}
#undef MAX_DATA_BUFFER_LENGTH
}
