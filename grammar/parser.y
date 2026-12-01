%{
#include "instruction.h"
#include "parser_context.h"
#include "utils.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

void yyerror (ParserContext *ctx, const char *msg);
extern int yylex(ParserContext *ctx);
extern int yylineno;
// extern int yyleng;
extern char *yytext;
extern FILE *yyin;
extern FILE *yyout;

static void
emit(ParserContext *ctx, const char *mnemonic, uint8_t opcode, Expr *arg, InstrType type)
{
	if (i_emit(&ctx->instructions, mnemonic, (uint16_t)ctx->lc, opcode, arg, type) == NULL) {
		parser_context_error(ctx, "Out of memory while emitting instruction '%s'.",
				     mnemonic);
		expr_destroy(arg);
	}
}

static Expr *
number_expr(ParserContext *ctx, uint16_t value)
{
	Expr *e = new_number_const_expr(value);
	if (e == NULL) {
		parser_context_error(ctx, "Out of memory while creating numeric expression.");
	}
	return e;
}

static Expr *
string_expr(ParserContext *ctx, char *text)
{
	Expr *e = new_string_const_expr(text);
	if (e == NULL) {
		parser_context_error(ctx, "Out of memory while creating string expression.");
	}
	free(text);
	return e;
}

static void
define_label(ParserContext *ctx, char *name)
{
	Symbol *symbol = st_new_symbol(name, (uint16_t)ctx->lc, false);
	if (symbol == NULL) {
		parser_context_error(ctx, "Out of memory while defining label '%s'.", name);
		free(name);
		return;
	}

	st_insert(ctx->symbols, symbol);
	free(name);
}

static Expr *
label_expr(ParserContext *ctx, char *name)
{
	Symbol *label = st_lookup(ctx->symbols, name);
	Expr *e = NULL;
	if (label == NULL) {
		if (!unresolved_insert(ctx, name, ctx->instructions.count,
				       (unsigned int)yylineno)) {
			parser_context_error(ctx,
					     "Out of memory while recording unresolved label '%s'.",
					     name);
		}
	} else {
		e = number_expr(ctx, label->value);
	}
	free(name);
	return e;
}
%}

%code requires {
#include "parser_context.h"
}

%parse-param { ParserContext *ctx }
%lex-param { ParserContext *ctx }

%defines "include/parser.h"
%output "src/parser.c"

%start program
%union {
    char*   string_val;
    char    char_val;
    uint16_t int_val;
    uint8_t opcode;
    struct expr*   expr_val;
}

%token<string_val>  MOV MVI LXI LDA STA LHLD SHLD LDAX STAX XCHG
%token<string_val>  ADD ADI ADC ACI SUB SUI SBB SBI INR DCR INX DCX DAD DAA
%token<string_val>  ANA ANI XRA XRI ORA ORI CMP CPI RLC RRC RAL RAR CMA CMC STC
%token<string_val>  JMP JC JNC JZ JNZ JP JM JPE JPO CALL CC CNC CZ CNZ CP CM CPE CPO RET RC RNC RZ RNZ RP RM RPE RPO
%token<string_val>  PUSH POP XTHL SPHL IN OUT EI DI HLT NOP RST
%token<string_val>  ORG END EQU DB DW DS IF ENDIF SET PCHL
%token<int_val>  A B C D E H L M SP
%token<string_val>  TOK_EOL
%token<string_val>  ',' ':' '+' '-' '*' '/' '(' ')' '$' MODULO NOT AND OR XOR SHR SHL
%token<string_val> NAME
%token<int_val> HEX_NUMBER DEC_NUMBER OCT_NUMBER BIN_NUMBER
%token<string_val> STR_CONST

%type<int_val> register reg_pair
%type<opcode>  data_transfer arithmetic logical branch stack_io control
%type<expr_val> immediate primary term expr


%left OR XOR
%left AND
%left '+' '-'
%left '*' '/' MODULO SHR SHL
%right NOT UMINUS
%left '(' ')'

%%
program: program line TOK_EOL| %empty;

line
    : label instruction  { ; }
    | instruction        { ; }
    | label              { ; }
    | %empty
    ;

instruction
    : data_transfer 
    | arithmetic 
    | logical 
    | branch 
    | stack_io 
    | control 
    | directives
    ;

data_transfer
    : MOV register[reg1] ',' register[reg2]
    { 
        uint8_t opcode =  0b01000000 | ($reg1 << 3) | ($reg2);
        emit(ctx, "MOV", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | MVI register ',' expr
    { 
        uint8_t opcode =  0b00000110 | ($register << 3);
        emit(ctx, "MVI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | LXI reg_pair ',' expr
    { 
        uint8_t opcode =  0b00000001 | ( $reg_pair << 4);
        emit(ctx, "LXI", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | LDA expr
    { 
        uint8_t opcode =  0b00111010;
        emit(ctx, "LDA", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | STA expr
    {
        uint8_t opcode =  0b00110010;
        emit(ctx, "STA", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | LDAX reg_pair
    { 
        uint8_t opcode =  0b00001010 | ( $reg_pair << 4);
        emit(ctx, "LDAX", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | STAX reg_pair
    { 
        uint8_t opcode =  0b00000010 | ( $reg_pair << 4);
        emit(ctx, "STAX", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | LHLD expr
    { 
        uint8_t opcode =  0b00101010;
        emit(ctx, "LHLD", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | SHLD expr
    { 
        uint8_t opcode =  0b00100010;
        emit(ctx, "SHLD", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | XCHG
    { 
        uint8_t opcode =  0b11101011;
        emit(ctx, "XCHG", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

arithmetic
    : ADD register
    {
        uint8_t opcode =  0b10000000 | ($register);
        emit(ctx, "ADD", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ADI expr
    {
        uint8_t opcode =  0b11000110;
        emit(ctx, "ADI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | ADC register
    {
        uint8_t opcode =  0b10001000 | ($register);
        emit(ctx, "ADC", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ACI expr
    {
        uint8_t opcode =  0b11001110;
        emit(ctx, "ACI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | SUB register
    {
        uint8_t opcode =  0b10010000 | ($register);
        emit(ctx, "SUB", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | SUI expr
    {
        uint8_t opcode =  0b11010110;
        emit(ctx, "SUI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | SBB register
    {
        uint8_t opcode =  0b10011000 | ($register);
        emit(ctx, "SBB", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | SBI expr
    {
        uint8_t opcode =  0b11011110;
        emit(ctx, "SBI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | INR register
    {
        uint8_t opcode =  0b00000100 | ($register << 3);
        emit(ctx, "INR", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DCR register
    {
        uint8_t opcode =  0b00000101 | ($register << 3);
        emit(ctx, "DCR", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | INX reg_pair
    {
        uint8_t opcode =  0b00000011 | ($reg_pair << 4);
        emit(ctx, "INX", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DCX reg_pair
    {
        uint8_t opcode =  0b00001011 | ($reg_pair << 4);
        emit(ctx, "DCX", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DAD reg_pair
    {
        uint8_t opcode =  0b00001001 | ($reg_pair << 4);
        emit(ctx, "DAD", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DAA
    {
        uint8_t opcode =  0b00100111;
        emit(ctx, "DAA", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

logical
    : ANA register
    {
        uint8_t opcode = 0b10100000 | $register;
        emit(ctx, "ANA", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ANI expr
    {
        uint8_t opcode = 0b11100110;
        emit(ctx, "ANI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | XRA register
    {
        uint8_t opcode = 0b10101000 | $register;
        emit(ctx, "XRA", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | XRI expr
    {
        uint8_t opcode = 0b11101110;
        emit(ctx, "XRI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | ORA register
    {
        uint8_t opcode = 0b10110000| $register;
        emit(ctx, "ORA", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ORI expr
    {
        uint8_t opcode = 0b11110110;
        emit(ctx, "ORI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | CMP register
    {
        uint8_t opcode = 0b10111000| $register;
        emit(ctx, "CMP", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | CPI expr
    {
        uint8_t opcode = 0b11111110;
        emit(ctx, "CPI", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | RLC
    {
        uint8_t opcode = 0b00000111;
        emit(ctx, "RLC", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RRC
    {
        uint8_t opcode = 0b00001111;
        emit(ctx, "RRC", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RAL
    {
        uint8_t opcode = 0b00010111;
        emit(ctx, "RAL", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RAR
    {
        uint8_t opcode = 0b00011111;
        emit(ctx, "RAR", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | CMA
    {
        uint8_t opcode = 0b00101111;
        emit(ctx, "CMA", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | CMC
    {
        uint8_t opcode = 0b00111111;
        emit(ctx, "CMC", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | STC
    {
        uint8_t opcode = 0b00110111;
        emit(ctx, "STC", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

branch
    : JMP expr
    {
        uint8_t opcode = 0b11000011;
        emit(ctx, "JMP", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JC expr
    {
        uint8_t opcode = 0b11011010;
        emit(ctx, "JC", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JNC expr
    {
        uint8_t opcode = 0b11010010;
        emit(ctx, "JNC", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JZ expr
    {
        uint8_t opcode = 0b11001010;
        emit(ctx, "JZ", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JNZ expr
    {
        uint8_t opcode = 0b11000010;
        emit(ctx, "JNZ", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JP expr
    {
        uint8_t opcode = 0b11110010;
        emit(ctx, "JP", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JM expr
    {
        uint8_t opcode = 0b11111010;
        emit(ctx, "JM", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JPE expr
    {
        uint8_t opcode = 0b11101010;
        emit(ctx, "JPE", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JPO expr
    {
        uint8_t opcode = 0b11100010;
        emit(ctx, "JPO", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CALL expr
    {
        uint8_t opcode = 0b11001101;
        emit(ctx, "CALL", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CC expr
    {
        uint8_t opcode = 0b11011100;
        emit(ctx, "CC", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CNC expr
    {
        uint8_t opcode = 0b11010100;
        emit(ctx, "CNC", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CZ expr
    {
        uint8_t opcode = 0b11001100;
        emit(ctx, "CZ", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CNZ expr
    {
        uint8_t opcode = 0b11000100;
        emit(ctx, "CNZ", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CP expr
    {
        uint8_t opcode = 0b11110100;
        emit(ctx, "CP", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CM expr
    {
        uint8_t opcode = 0b11111100;
        emit(ctx, "CM", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CPE expr
    {
        uint8_t opcode = 0b11101100;
        emit(ctx, "CPE", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CPO expr
    {
        uint8_t opcode = 0b11100100;
        emit(ctx, "CPO", opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | RET
    {
        uint8_t opcode = 0b11001001;
        emit(ctx, "RET", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RC
    {
        uint8_t opcode = 0b11011000;
        emit(ctx, "RC", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RNC
    {
        uint8_t opcode = 0b11010000;
        emit(ctx, "RNC", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RZ
    {
        uint8_t opcode = 0b11001000;
        emit(ctx, "RZ", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RNZ
    {
        uint8_t opcode = 0b11000000;
        emit(ctx, "RNZ", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RP
    {
        uint8_t opcode = 0b11110000;
        emit(ctx, "RP", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RM
    {
        uint8_t opcode = 0b11111000;
        emit(ctx, "RM", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RPE
    {
        uint8_t opcode = 0b11101000;
        emit(ctx, "RPE", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RPO
    {
        uint8_t opcode = 0b11100000;
        emit(ctx, "RPO", opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | PCHL
    {
        uint8_t opcode = 0b11101001;
        emit(ctx, "PCHL", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

stack_io
    : PUSH reg_pair
    {
        uint8_t opcode = 0b11000101 | ($reg_pair << 4);
        emit(ctx, "PUSH", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | POP reg_pair
    {
        uint8_t opcode = 0b11000001 | ($reg_pair << 4);
        emit(ctx, "POP", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | XTHL
    {
        uint8_t opcode = 0b11100011;
        emit(ctx, "XTHL", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | SPHL
    {
        uint8_t opcode = 0b11111001;
        emit(ctx, "SPHL", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | IN expr
    {
        uint8_t opcode = 0b11011011;
        emit(ctx, "IN", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | OUT expr
    {
        uint8_t opcode = 0b11010011;
        emit(ctx, "OUT", opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    ;

control
    : EI
    {
        uint8_t opcode =  0b11111011;
        emit(ctx, "EI", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DI
    {
        uint8_t opcode =  0b11110011;
        emit(ctx, "DI", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | NOP
    { 
        uint8_t opcode =  0;
        emit(ctx, "NOP", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | HLT
    {
        uint8_t opcode =  0b01110110;
        emit(ctx, "HLT", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RST expr
    {
        // Note: "exp" must evaluate to a number in the range 0bOOO to 0b111
        uint16_t value = ($expr != NULL) ? $expr->number_const : 0;
        uint8_t opcode = 0b11000111 | (value << 3);
        emit(ctx, "RST", opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
        expr_destroy($expr);
    }
    ;

directives
    : ORG expr
    {
        if ($expr != NULL) {
            ctx->lc = $expr->number_const;
            expr_destroy($expr);
        }
    }
    | END
    | NAME EQU expr { free($NAME); expr_destroy($expr); }
    | DB expr { expr_destroy($expr); }
    | DW expr { expr_destroy($expr); }
    | DS expr { expr_destroy($expr); }
    | IF
    | ENDIF
    | SET

label
    : NAME ':' { define_label(ctx, $NAME); }
    ;


expr
    : expr[expr1] '+' expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_ADD, "addition operation (+)"); }
    | expr[expr1] '-' expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_SUB, "subtraction operation (-)"); }
    | expr[expr1] '*' expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_MUL, "multiplication operation (*)"); }
    | expr[expr1] '/' expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_DIV, "division operation (/)"); }
    | expr[expr1] MODULO expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_MOD, "modulo operation (MOD)"); }
    | expr[expr1] AND expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_AND, "bitwise AND operation (AND)"); }
    | expr[expr1] OR expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_OR, "bitwise OR operation (OR)"); }
    | expr[expr1] XOR expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_XOR, "bitwise XOR operation (XOR)"); }
    | expr[expr1] SHR expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_SHR, "shift right operation (SHR)"); }
    | expr[expr1] SHL expr[expr2]
    { $$ = expr_binary(ctx, $expr1, $expr2, EXPR_SHL, "shift left operation (SHL)"); }
    | term { $$ = $term; }
    ;

term
    : '(' expr ')' { $term = $expr; }
    | '-' expr %prec UMINUS { $term = expr_negate(ctx, $expr); }
    | NOT expr { $term = expr_bitwise_not(ctx, $expr); }
    | primary { $term = $primary; }
    ;


primary
    : NAME { $primary = label_expr(ctx, $NAME); }
    | immediate { $primary = $immediate; }
    | STR_CONST { $primary = string_expr(ctx, $STR_CONST); }
    ;


immediate
    : HEX_NUMBER { $immediate = number_expr(ctx, $HEX_NUMBER); }
    | DEC_NUMBER { $immediate = number_expr(ctx, $DEC_NUMBER); }
    | OCT_NUMBER { $immediate = number_expr(ctx, $OCT_NUMBER); }
    | BIN_NUMBER { $immediate = number_expr(ctx, $BIN_NUMBER); }
    ;

reg_pair
    : B { $reg_pair = 0; } 
    | D { $reg_pair = 1; }
    | H { $reg_pair = 2; }
    | SP { $reg_pair = 3; }
    ;

register
    : B { $register = 0; }
    | C { $register = 1; }
    | D { $register = 2; }
    | E { $register = 3; }
    | H { $register = 4; }
    | L { $register = 5; }
    | M { $register = 6; }
    | A { $register = 7; }
    ;
%%

// This function has not been tested!
void yyerror(ParserContext *ctx, const char *msg) {
    ctx->error_count++;
    fprintf(stderr, "Error: %s at line %d", msg, yylineno);
    if (yytext && yytext[0] != '\0') {
        fprintf(stderr, ", near '%s'", yytext);
    }
    fprintf(stderr, "\n");
}

int
main(int argc, char **argv)
{
	ParserContext ctx;
	int status = EXIT_SUCCESS;
	int parse_status = 0;

	if (!parser_context_init(&ctx)) {
		fprintf(stderr, "Cannot initialize assembler context.\n");
		return EXIT_FAILURE;
	}

	if (argc == 3) {
		if (!(yyin = fopen(argv[1], "r"))) {
			fprintf(stderr, "Cannot read file %s.\n", argv[1]);
			perror("");
			status = EXIT_FAILURE;
			goto cleanup;
		}
		if (!(yyout = fopen(argv[2], "w"))) {
			fprintf(stderr, "Cannot write file %s.\n", argv[2]);
			perror("");
			status = EXIT_FAILURE;
			goto cleanup;
		}
	} else if (argc == 2) {
		if (!(yyin = fopen(argv[1], "r"))) {
			fprintf(stderr, "Cannot read file %s.\n", argv[1]);
			perror("");
			status = EXIT_FAILURE;
			goto cleanup;
		}
	} else {
		yyin = stdin;
	}

	parse_status = yyparse(&ctx);
	patch_unresolved_labels(&ctx);
	if (ctx.error_count == 0) {
		i_printInstructions(&ctx.instructions);
		st_print(ctx.symbols);
	}
	i_generate_intel_hex(&ctx.instructions);
	status = (ctx.error_count > 0 || parse_status != 0) ? EXIT_FAILURE : EXIT_SUCCESS;

cleanup:
	if (yyin != NULL && yyin != stdin) {
		fclose(yyin);
	}
	if (yyout != NULL && yyout != stdout) {
		fclose(yyout);
	}
	parser_context_destroy(&ctx);
	return status;
}
