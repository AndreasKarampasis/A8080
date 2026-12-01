#ifndef __PARSER_CONTEXT_H__
#define __PARSER_CONTEXT_H__

#include <stddef.h>

#include "instruction.h"
#include "symboltable.h"

typedef struct _parser_context {
	Symboltable *symbols;
	InstructionList instructions;
	size_t lc;
	unsigned int error_count;
} ParserContext;

#endif
