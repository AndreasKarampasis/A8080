# Repository notes

## Build and verification
- Toolchain is `gcc`, `flex`, and `bison`. The Makefile creates `obj/` automatically through an order-only prerequisite, so a fresh checkout builds without a manual `mkdir`.
- `make` regenerates `src/parser.c`, `src/lexer.c`, `include/parser.h`, and `include/lexer.h` from `grammar/`. `include/lexer.h` is now untracked and ignored so builds do not dirty git; don't commit any generated files. `make clean` removes `obj/`, all four generated files, and `a8080`.
- The binary is `a8080`, not `./A8080` (the README is stale). Usage: `./a8080 [input.asm [output]]`; no arguments reads stdin. `output` is only flex's `yyout` for string-lex errors — assembled output always goes to stdout and no binary/HEX file is written.
- Runs print debug instruction and symbol tables plus an incomplete Intel HEX line from `i_generate_intel_hex()`. Syntax, undefined-label, and lexer diagnostics increment `ParserContext.error_count`; `main()` returns exit code 1 when it is nonzero or `yyparse()` fails.
- `make test` is a no-op: `TEST_PHASES` is empty and it globs `tests/*.al` while fixtures are `.asm`. Run fixtures manually, e.g. `./a8080 tests/simple_loop.asm`. There is no assertion harness; `tests/error01.asm` triggers a syntax error, `tests/test.asm` is currently invalid, and `tests/duplicate_labels.asm` does not actually report the duplicate.

## Code layout and gotchas
- `main()`, opcode encoding, and `LC` (location counter) updates live in `grammar/parser.y`; change encoding there. Parser state (`symbols`, `instructions`, `lc`, `error_count`) is in `ParserContext` (`include/parser_context.h`), passed into Bison via `%parse-param`/`%lex-param`. `src/instruction.c` only stores and prints an `InstructionList`.
- `LC` advances by the `InstrType` enum values `REGISTER=1`, `IMMEDIATE=2`, `DIRECT=3` (`include/instruction.h`), which double as instruction lengths.
- The lexer is case-sensitive and accepts uppercase mnemonics only (`%option caseless` is commented out). `NAME` is `[a-zA-Z?@]+`, so labels cannot contain digits or underscores. `;` starts a comment, but `{`/`}` terminate it and become illegal characters. Numeric suffixes are `H`, optional `D`, `O`, and `B`; octal is incorrectly converted with `strtol(..., 10)` in `grammar/lexer.l`.
- Forward label references are stored as pending instruction-array indices and patched after parsing (`src/utils.c`). Reordering or changing the number of emitted instructions can patch the wrong operand.
- Expressions fold at parse time (`src/expr.c`); using a string in arithmetic calls `comp_error()` and exits. `ORG` and `RST` read `Expr->number_const` directly.
- Directives `END`, `EQU`, `DB`, `DW`, `DS`, `IF`, `ENDIF`, and `SET` are parsed but do nothing; only `ORG` changes `LC`. Duplicate labels are silently ignored (`st_insert` keeps the existing symbol).
- C style is defined by `.clang-format` (LLVM, tabs width 8, Linux braces, 100 columns, return type on its own line for definitions). There is no lint/format target and no CI configuration.
