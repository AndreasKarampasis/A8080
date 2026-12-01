#include "utils.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "expr.h"
#include "instruction.h"
#include "parser_context.h"

#define UNRESOLVED_EXPAND_SIZE 1024

static bool
unresolved_expand(ParserContext *ctx)
{
	size_t new_capacity = ctx->unresolved_labels.capacity + UNRESOLVED_EXPAND_SIZE;
	UnresolvedLabel *items =
		realloc(ctx->unresolved_labels.items, new_capacity * sizeof(*items));
	if (items == NULL) {
		return false;
	}

	ctx->unresolved_labels.items = items;
	ctx->unresolved_labels.capacity = new_capacity;
	return true;
}

bool
unresolved_insert(ParserContext *ctx, const char *label, const unsigned int index,
		  const unsigned int line)
{
	char *key = strdup(label);
	if (key == NULL) {
		return false;
	}

	if (ctx->unresolved_labels.count == ctx->unresolved_labels.capacity) {
		if (!unresolved_expand(ctx)) {
			free(key);
			return false;
		}
	}

	UnresolvedLabel *entry = &ctx->unresolved_labels.items[ctx->unresolved_labels.count++];
	entry->key = key;
	entry->value = index;
	entry->label_line = line;
	return true;
}

void
patch_unresolved_labels(ParserContext *ctx)
{
	for (size_t i = 0; i < ctx->unresolved_labels.count; ++i) {
		UnresolvedLabel *label = &ctx->unresolved_labels.items[i];
		Symbol *s = st_lookup(ctx->symbols, label->key);
		if (s == NULL) {
			printf("\x1B[31mError:\x1B[0m Undefined label '%s'.\n", label->key);
			printf("  | \x1B[36mNote:\x1B[0m Label '%s' used at line %u\n", label->key,
			       label->label_line);
			ctx->error_count++;
		} else if (label->value >= ctx->instructions.count) {
			parser_context_error(ctx,
					     "Instruction index %u for label '%s' is out of range.",
					     label->value, label->key);
		} else {
			Expr *operand = new_number_const_expr(s->value);
			if (operand == NULL) {
				parser_context_error(ctx,
						     "Out of memory while resolving label '%s'.",
						     label->key);
			} else {
				expr_destroy(ctx->instructions.items[label->value].operand);
				ctx->instructions.items[label->value].operand = operand;
			}
		}

		free(label->key);
		label->key = NULL;
	}
}
