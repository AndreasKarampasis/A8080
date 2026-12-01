#include "parser_context.h"

#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "instruction.h"
#include "symboltable.h"

bool
parser_context_init(ParserContext *ctx)
{
	memset(ctx, 0, sizeof(*ctx));
	ctx->symbols = st_new(32, hash);
	return ctx->symbols != NULL;
}

void
parser_context_destroy(ParserContext *ctx)
{
	if (ctx == NULL) {
		return;
	}

	i_destroy(&ctx->instructions);

	for (size_t i = 0; i < ctx->unresolved_labels.count; ++i) {
		free(ctx->unresolved_labels.items[i].key);
	}
	free(ctx->unresolved_labels.items);

	st_destroy(ctx->symbols);
	memset(ctx, 0, sizeof(*ctx));
}

void
parser_context_error(ParserContext *ctx, const char *fmt, ...)
{
	va_list args;
	va_start(args, fmt);

	fprintf(stderr, "\033[1;31mError:\033[0m ");
	vfprintf(stderr, fmt, args);
	fprintf(stderr, "\n");

	va_end(args);
	ctx->error_count++;
}
