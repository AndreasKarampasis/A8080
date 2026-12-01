#ifndef __PARSER_CONTEXT_H__
#define __PARSER_CONTEXT_H__

#include <stdbool.h>
#include <stddef.h>

#include "instruction.h"
#include "symboltable.h"

typedef struct _unresolved_label {
	char *key;
	unsigned int value;
	unsigned int label_line;
} UnresolvedLabel;

typedef struct _unresolved_label_list {
	UnresolvedLabel *items;
	size_t count;
	size_t capacity;
} UnresolvedLabelList;

typedef struct _parser_context {
	Symboltable *symbols;
	InstructionList instructions;
	UnresolvedLabelList unresolved_labels;
	size_t lc;
	unsigned int error_count;
} ParserContext;

bool parser_context_init(ParserContext *ctx);
void parser_context_destroy(ParserContext *ctx);
void parser_context_error(ParserContext *ctx, const char *fmt, ...);

#endif
