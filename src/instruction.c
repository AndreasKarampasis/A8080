#include "instruction.h"

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define EXPAND_SIZE 1024

/**
 * @brief Expands the instruction list when it reaches capacity.
 *
 * This function reallocates the memory for the instruction list by increasing its capacity.
 * If the list is not empty, it copies the current content to the newly allocated memory and frees
 * the old memory. The capacity is increased by a predefined size (EXPAND_SIZE).
 *
 * @note The capacity and current size must be equal when this function is called.
 */
static void
i_expand(InstructionList *list)
{
	assert(list->capacity == list->count);

	size_t current_size = list->capacity * sizeof(Instruction);
	size_t new_size = current_size + EXPAND_SIZE * sizeof(Instruction);

	Instruction *p = (Instruction *)malloc(new_size);
	if (p == NULL) {
		perror("Error expanding instruction list");
		exit(EXIT_FAILURE);
	}

	if (list->items) {
		memcpy(p, list->items, current_size);
		free(list->items);
	}

	list->items = p;
	list->capacity += EXPAND_SIZE;
}

/**
 * @brief Emits a new instruction and adds it to the list of instructions.
 *
 * This function creates a new instruction with the provided parameters and adds it
 * to the instruction list. If the list is full, it calls `i_expand()` to increase the
 * capacity before adding the new instruction.
 *
 * @param list The instruction list to append to.
 * @param mnemonic The mnemonic of the instruction (e.g., MOV, ADD).
 * @param addr The address of the instruction.
 * @param op The opcode of the instruction.
 * @param arg The first operand of the instruction.
 * @param type The type of the instruction (REGISTER, IMMEDIATE, or DIRECT).
 *
 * @return A pointer to the newly emitted instruction.
 */
Instruction *
i_emit(InstructionList *list, const char *mnemonic, uint16_t addr, uint8_t op, Expr *arg,
       InstrType type)
{
	if (list->count == list->capacity) {
		i_expand(list);
	}
	Instruction *i = list->items + list->count++;
	i->mnemonic = strdup(mnemonic);
	i->address = addr;
	i->opcode = op;
	i->operand = arg;
	i->type = type;
	return i;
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
