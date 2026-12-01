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
        i_emit(&ctx->instructions, "MOV", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | MVI register ',' expr
    { 
        uint8_t opcode =  0b00000110 | ($register << 3);
        i_emit(&ctx->instructions, "MVI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | LXI reg_pair ',' expr
    { 
        uint8_t opcode =  0b00000001 | ( $reg_pair << 4);
        i_emit(&ctx->instructions, "LXI", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | LDA expr
    { 
        uint8_t opcode =  0b00111010;
        i_emit(&ctx->instructions, "LDA", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | STA expr
    {
        uint8_t opcode =  0b00110010;
        i_emit(&ctx->instructions, "STA", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | LDAX reg_pair
    { 
        uint8_t opcode =  0b00001010 | ( $reg_pair << 4);
        i_emit(&ctx->instructions, "LDAX", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | STAX reg_pair
    { 
        uint8_t opcode =  0b00000010 | ( $reg_pair << 4);
        i_emit(&ctx->instructions, "STAX", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | LHLD expr
    { 
        uint8_t opcode =  0b00101010;
        i_emit(&ctx->instructions, "LHLD", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | SHLD expr
    { 
        uint8_t opcode =  0b00100010;
        i_emit(&ctx->instructions, "SHLD", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | XCHG
    { 
        uint8_t opcode =  0b11101011;
        i_emit(&ctx->instructions, "XCHG", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

arithmetic
    : ADD register
    {
        uint8_t opcode =  0b10000000 | ($register);
        i_emit(&ctx->instructions, "ADD", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ADI expr
    {
        uint8_t opcode =  0b11000110;
        i_emit(&ctx->instructions, "ADI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | ADC register
    {
        uint8_t opcode =  0b10001000 | ($register);
        i_emit(&ctx->instructions, "ADC", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ACI expr
    {
        uint8_t opcode =  0b11001110;
        i_emit(&ctx->instructions, "ACI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | SUB register
    {
        uint8_t opcode =  0b10010000 | ($register);
        i_emit(&ctx->instructions, "SUB", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | SUI expr
    {
        uint8_t opcode =  0b11010110;
        i_emit(&ctx->instructions, "SUI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | SBB register
    {
        uint8_t opcode =  0b10011000 | ($register);
        i_emit(&ctx->instructions, "SBB", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | SBI expr
    {
        uint8_t opcode =  0b11011110;
        i_emit(&ctx->instructions, "SBI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | INR register
    {
        uint8_t opcode =  0b00000100 | ($register << 3);
        i_emit(&ctx->instructions, "INR", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DCR register
    {
        uint8_t opcode =  0b00000101 | ($register << 3);
        i_emit(&ctx->instructions, "DCR", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | INX reg_pair
    {
        uint8_t opcode =  0b00000011 | ($reg_pair << 4);
        i_emit(&ctx->instructions, "INX", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DCX reg_pair
    {
        uint8_t opcode =  0b00001011 | ($reg_pair << 4);
        i_emit(&ctx->instructions, "DCX", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DAD reg_pair
    {
        uint8_t opcode =  0b00001001 | ($reg_pair << 4);
        i_emit(&ctx->instructions, "DAD", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DAA
    {
        uint8_t opcode =  0b00100111;
        i_emit(&ctx->instructions, "DAA", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

logical
    : ANA register
    {
        uint8_t opcode = 0b10100000 | $register;
        i_emit(&ctx->instructions, "ANA", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ANI expr
    {
        uint8_t opcode = 0b11100110;
        i_emit(&ctx->instructions, "ANI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | XRA register
    {
        uint8_t opcode = 0b10101000 | $register;
        i_emit(&ctx->instructions, "XRA", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | XRI expr
    {
        uint8_t opcode = 0b11101110;
        i_emit(&ctx->instructions, "XRI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | ORA register
    {
        uint8_t opcode = 0b10110000| $register;
        i_emit(&ctx->instructions, "ORA", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | ORI expr
    {
        uint8_t opcode = 0b11110110;
        i_emit(&ctx->instructions, "ORI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | CMP register
    {
        uint8_t opcode = 0b10111000| $register;
        i_emit(&ctx->instructions, "CMP", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | CPI expr
    {
        uint8_t opcode = 0b11111110;
        i_emit(&ctx->instructions, "CPI", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | RLC
    {
        uint8_t opcode = 0b00000111;
        i_emit(&ctx->instructions, "RLC", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RRC
    {
        uint8_t opcode = 0b00001111;
        i_emit(&ctx->instructions, "RRC", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RAL
    {
        uint8_t opcode = 0b00010111;
        i_emit(&ctx->instructions, "RAL", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RAR
    {
        uint8_t opcode = 0b00011111;
        i_emit(&ctx->instructions, "RAR", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | CMA
    {
        uint8_t opcode = 0b00101111;
        i_emit(&ctx->instructions, "CMA", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | CMC
    {
        uint8_t opcode = 0b00111111;
        i_emit(&ctx->instructions, "CMC", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | STC
    {
        uint8_t opcode = 0b00110111;
        i_emit(&ctx->instructions, "STC", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

branch
    : JMP expr
    {
        uint8_t opcode = 0b11000011;
        i_emit(&ctx->instructions, "JMP", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JC expr
    {
        uint8_t opcode = 0b11011010;
        i_emit(&ctx->instructions, "JC", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JNC expr
    {
        uint8_t opcode = 0b11010010;
        i_emit(&ctx->instructions, "JNC", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JZ expr
    {
        uint8_t opcode = 0b11001010;
        i_emit(&ctx->instructions, "JZ", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JNZ expr
    {
        uint8_t opcode = 0b11000010;
        i_emit(&ctx->instructions, "JNZ", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JP expr
    {
        uint8_t opcode = 0b11110010;
        i_emit(&ctx->instructions, "JP", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JM expr
    {
        uint8_t opcode = 0b11111010;
        i_emit(&ctx->instructions, "JM", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JPE expr
    {
        uint8_t opcode = 0b11101010;
        i_emit(&ctx->instructions, "JPE", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | JPO expr
    {
        uint8_t opcode = 0b11100010;
        i_emit(&ctx->instructions, "JPO", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CALL expr
    {
        uint8_t opcode = 0b11001101;
        i_emit(&ctx->instructions, "CALL", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CC expr
    {
        uint8_t opcode = 0b11011100;
        i_emit(&ctx->instructions, "CC", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CNC expr
    {
        uint8_t opcode = 0b11010100;
        i_emit(&ctx->instructions, "CNC", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CZ expr
    {
        uint8_t opcode = 0b11001100;
        i_emit(&ctx->instructions, "CZ", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CNZ expr
    {
        uint8_t opcode = 0b11000100;
        i_emit(&ctx->instructions, "CNZ", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CP expr
    {
        uint8_t opcode = 0b11110100;
        i_emit(&ctx->instructions, "CP", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CM expr
    {
        uint8_t opcode = 0b11111100;
        i_emit(&ctx->instructions, "CM", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CPE expr
    {
        uint8_t opcode = 0b11101100;
        i_emit(&ctx->instructions, "CPE", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | CPO expr
    {
        uint8_t opcode = 0b11100100;
        i_emit(&ctx->instructions, "CPO", ctx->lc, opcode, $expr, DIRECT);
        ctx->lc = ctx->lc + DIRECT;
    }
    | RET
    {
        uint8_t opcode = 0b11001001;
        i_emit(&ctx->instructions, "RET", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RC
    {
        uint8_t opcode = 0b11011000;
        i_emit(&ctx->instructions, "RC", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RNC
    {
        uint8_t opcode = 0b11010000;
        i_emit(&ctx->instructions, "RNC", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RZ
    {
        uint8_t opcode = 0b11001000;
        i_emit(&ctx->instructions, "RZ", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RNZ
    {
        uint8_t opcode = 0b11000000;
        i_emit(&ctx->instructions, "RNZ", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RP
    {
        uint8_t opcode = 0b11110000;
        i_emit(&ctx->instructions, "RP", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RM
    {
        uint8_t opcode = 0b11111000;
        i_emit(&ctx->instructions, "RM", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RPE
    {
        uint8_t opcode = 0b11101000;
        i_emit(&ctx->instructions, "RPE", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RPO
    {
        uint8_t opcode = 0b11100000;
        i_emit(&ctx->instructions, "RPO", ctx->lc, opcode, NULL, DIRECT);
        ctx->lc = ctx->lc + REGISTER;
    }
    | PCHL
    {
        uint8_t opcode = 0b11101001;
        i_emit(&ctx->instructions, "PCHL", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

stack_io
    : PUSH reg_pair
    {
        uint8_t opcode = 0b11000101 | ($reg_pair << 4);
        i_emit(&ctx->instructions, "PUSH", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | POP reg_pair
    {
        uint8_t opcode = 0b11000001 | ($reg_pair << 4);
        i_emit(&ctx->instructions, "POP", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | XTHL
    {
        uint8_t opcode = 0b11100011;
        i_emit(&ctx->instructions, "XTHL", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | SPHL
    {
        uint8_t opcode = 0b11111001;
        i_emit(&ctx->instructions, "SPHL", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | IN expr
    {
        uint8_t opcode = 0b11011011;
        i_emit(&ctx->instructions, "IN", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    | OUT expr
    {
        uint8_t opcode = 0b11010011;
        i_emit(&ctx->instructions, "OUT", ctx->lc, opcode, $expr, IMMEDIATE);
        ctx->lc = ctx->lc + IMMEDIATE;
    }
    ;

control
    : EI
    {
        uint8_t opcode =  0b11111011;
        i_emit(&ctx->instructions, "EI", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | DI
    {
        uint8_t opcode =  0b11110011;
        i_emit(&ctx->instructions, "DI", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | NOP
    { 
        uint8_t opcode =  0;
        i_emit(&ctx->instructions, "NOP", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | HLT
    {
        uint8_t opcode =  0b01110110;
        i_emit(&ctx->instructions, "HLT", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    | RST expr
    {
        // Note: "exp" must evaluate to a number in the range 0bOOO to 0b111
        uint8_t opcode = 0b11000111 | ($expr->number_const << 3);
        i_emit(&ctx->instructions, "RST", ctx->lc, opcode, NULL, REGISTER);
        ctx->lc = ctx->lc + REGISTER;
    }
    ;

directives
    : ORG expr { ctx->lc = $expr->number_const; }
    | END
    | NAME EQU expr
    | DB expr
    | DW expr
    | DS expr
    | IF 
    | ENDIF
    | SET 

label
    : NAME ':' { st_insert(ctx->symbols, st_new_symbol($NAME, ctx->lc, false)); }
    ;


expr
    : expr[expr1] '+' expr[expr2]
    { 
        expr_check_arith($expr1, "addition operation (+)");
        expr_check_arith($expr2, "addition operation (+)");
        $$ = new_number_const_expr($expr1->number_const + $expr2->number_const);

    }
    | expr[expr1] '-' expr[expr2]
    {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const - $expr2->number_const);
    }
    | expr[expr1] '*' expr[expr2]
    {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const * $expr2->number_const);
    }
    | expr[expr1] '/' expr[expr2]       {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const / $expr2->number_const);
    }
    | expr[expr1] MODULO expr[expr2]    {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const % $expr2->number_const);
    }
    | expr[expr1] AND expr[expr2]       {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const & $expr2->number_const);
    }
    | expr[expr1] OR expr[expr2]
    {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const | $expr2->number_const);
    }
    | expr[expr1] XOR expr[expr2]
    {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const ^ $expr2->number_const);
    }
    | expr[expr1] SHR expr[expr2]
    {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const >> $expr2->number_const);
    }
    | expr[expr1] SHL expr[expr2]
    {
        expr_check_arith($expr1, "TODO");
        expr_check_arith($expr2, "TODO");
        $$ = new_number_const_expr($expr1->number_const << $expr2->number_const);
    }
    | term { $$ = $term; }
    ;

term
    : '(' expr ')' { $term = $expr; }
    | '-' expr %prec UMINUS {
        $term = new_number_const_expr($expr->number_const * (-1));
    }
    | NOT expr  {
        $term = new_number_const_expr(~$expr->number_const);
    }
    | primary   { $term = $primary; }
    ;


primary
    : NAME
    { 
        Symbol *label = st_lookup(ctx->symbols, $NAME);
        if (!label) {
            unresolved_insert($NAME, ctx->instructions.count, yylineno);
            $primary =  NULL;
        }
        else {
            $primary = new_number_const_expr(label->value);
        }
    }
    | immediate { $primary = $immediate; }; 
    | STR_CONST { $primary = new_string_const_expr($STR_CONST); }
    ;


immediate
    : HEX_NUMBER    { $immediate = new_number_const_expr($HEX_NUMBER); }
    | DEC_NUMBER    { $immediate = new_number_const_expr($DEC_NUMBER); }
    | OCT_NUMBER    { $immediate = new_number_const_expr($OCT_NUMBER); }
    | BIN_NUMBER    { $immediate = new_number_const_expr($BIN_NUMBER); }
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

int main (int argc, char **argv) {
	if (argc == 3) {
		if ( !(yyin = fopen(argv[1], "r")) ) {
			fprintf(stderr, "Cannot read file %s.\n", argv[1]);
			perror("");
			return 1;
		}
		if ( !(yyout = fopen(argv[2], "w")) ) {
			fprintf(stderr, "Cannot write file %s.\n", argv[2]);
			perror("");
			return 1;
		}
	} 
	else if (argc == 2) {
		if ( !(yyin = fopen(argv[1], "r")) ) {
			fprintf(stderr, "Cannot read file %s.\n", argv[1]);
			perror("");
            return 1;
		}
	} 
	else {
		yyin = stdin;
	}
    
    ParserContext ctx = {0};
    ctx.symbols = st_new(32, hash);

    int parse_status = yyparse(&ctx);
    patch_unresolved_labels(&ctx);
    if (ctx.error_count == 0) {
        i_printInstructions(&ctx.instructions);
        st_print(ctx.symbols);
    }
    i_generate_intel_hex(&ctx.instructions);
    return (ctx.error_count > 0 || parse_status != 0) ? EXIT_FAILURE : EXIT_SUCCESS;
}
