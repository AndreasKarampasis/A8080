#include "expr.h"

#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "parser_context.h"

extern int yylineno;

static Expr *
new_expr(ExprType t)
{
	Expr *e = malloc(sizeof(*e));
	if (e == NULL) {
		return NULL;
	}

	memset(e, 0, sizeof(*e));
	e->type = t;
	return e;
}

Expr *
new_number_const_expr(const uint16_t num)
{
	Expr *e = new_expr(NUM_CONST);
	if (e == NULL) {
		return NULL;
	}

	e->number_const = num;
	return e;
}

Expr *
new_string_const_expr(const char *s)
{
	Expr *e = new_expr(STRING_CONST);
	if (e == NULL) {
		return NULL;
	}

	e->str_const = strdup(s);
	if (e->str_const == NULL) {
		free(e);
		return NULL;
	}
	return e;
}

void
expr_destroy(Expr *e)
{
	if (e == NULL) {
		return;
	}

	if (e->type == STRING_CONST) {
		free(e->str_const);
	}
	free(e);
}

static Expr *
expr_number(ParserContext *ctx, uint16_t value)
{
	Expr *e = new_number_const_expr(value);
	if (e == NULL) {
		parser_context_error(ctx, "Out of memory while creating expression.");
	}
	return e;
}

static void
expr_error(ParserContext *ctx, const char *fmt, ...)
{
	va_list args;
	va_start(args, fmt);

	fprintf(stderr, "\033[1;31mError:\033[0m%d ", yylineno);
	vfprintf(stderr, fmt, args);

	fprintf(stderr, "\nHint: Ensure the expression is valid for the given context.\n");

	va_end(args);
	ctx->error_count++;
}

static bool
expr_check_numeric(ParserContext *ctx, Expr *e, const char *context)
{
	if (e->type != STRING_CONST) {
		return true;
	}

	expr_error(ctx,
		   "Illegal expression used in %s.\n"
		   "  | Details: String constant encountered where a numeric value is "
		   "required.",
		   context);
	return false;
}

Expr *
expr_binary(ParserContext *ctx, Expr *lhs, Expr *rhs, ExprBinaryOp op, const char *context)
{
	if (lhs == NULL || rhs == NULL) {
		expr_destroy(lhs);
		expr_destroy(rhs);
		return NULL;
	}

	bool lhs_ok = expr_check_numeric(ctx, lhs, context);
	bool rhs_ok = expr_check_numeric(ctx, rhs, context);
	if (!lhs_ok || !rhs_ok) {
		expr_destroy(lhs);
		expr_destroy(rhs);
		return expr_number(ctx, 0);
	}

	uint16_t result = 0;
	switch (op) {
	case EXPR_ADD:
		result = lhs->number_const + rhs->number_const;
		break;
	case EXPR_SUB:
		result = lhs->number_const - rhs->number_const;
		break;
	case EXPR_MUL:
		result = lhs->number_const * rhs->number_const;
		break;
	case EXPR_DIV:
		result = lhs->number_const / rhs->number_const;
		break;
	case EXPR_MOD:
		result = lhs->number_const % rhs->number_const;
		break;
	case EXPR_AND:
		result = lhs->number_const & rhs->number_const;
		break;
	case EXPR_OR:
		result = lhs->number_const | rhs->number_const;
		break;
	case EXPR_XOR:
		result = lhs->number_const ^ rhs->number_const;
		break;
	case EXPR_SHR:
		result = lhs->number_const >> rhs->number_const;
		break;
	case EXPR_SHL:
		result = lhs->number_const << rhs->number_const;
		break;
	}

	expr_destroy(lhs);
	expr_destroy(rhs);
	return expr_number(ctx, result);
}

Expr *
expr_negate(ParserContext *ctx, Expr *value)
{
	if (value == NULL) {
		return NULL;
	}

	if (!expr_check_numeric(ctx, value, "unary minus (-)")) {
		expr_destroy(value);
		return expr_number(ctx, 0);
	}

	uint16_t result = value->number_const * (-1);
	expr_destroy(value);
	return expr_number(ctx, result);
}

Expr *
expr_bitwise_not(ParserContext *ctx, Expr *value)
{
	if (value == NULL) {
		return NULL;
	}

	if (!expr_check_numeric(ctx, value, "bitwise NOT (NOT)")) {
		expr_destroy(value);
		return expr_number(ctx, 0);
	}

	uint16_t result = ~value->number_const;
	expr_destroy(value);
	return expr_number(ctx, result);
}
