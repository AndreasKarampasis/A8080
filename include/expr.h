#ifndef __EXPR_H__
#define __EXPR_H__

#include <stdint.h>

typedef enum expr_type { STRING_CONST, NUM_CONST } ExprType;

typedef struct expr {
	ExprType type;
	char *str_const;
	uint16_t number_const;
} Expr;

typedef enum expr_binary_op {
	EXPR_ADD,
	EXPR_SUB,
	EXPR_MUL,
	EXPR_DIV,
	EXPR_MOD,
	EXPR_AND,
	EXPR_OR,
	EXPR_XOR,
	EXPR_SHR,
	EXPR_SHL
} ExprBinaryOp;

struct _parser_context;

Expr *new_number_const_expr(const uint16_t num);

Expr *new_string_const_expr(const char *s);

Expr *expr_binary(struct _parser_context *ctx, Expr *lhs, Expr *rhs, ExprBinaryOp op,
		  const char *context);

Expr *expr_negate(struct _parser_context *ctx, Expr *value);

Expr *expr_bitwise_not(struct _parser_context *ctx, Expr *value);

void expr_destroy(Expr *e);

#endif
