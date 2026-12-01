# Compiler and compiler flags
CC ?= gcc
# C23 draft is needed for the binary constants used by the grammar.  The
# POSIX feature macro exposes fileno() when building on glibc systems.
CSTD ?= -std=c2x
WARNFLAGS ?= -Wall -Wextra -Wpedantic
ifeq ($(DEBUG),1)
OPTFLAGS ?= -O0 -g3
else
OPTFLAGS ?= -O2 -g
endif
CFLAGS ?= $(CSTD) $(WARNFLAGS) $(OPTFLAGS)
LDFLAGS ?=
LDLIBS ?=
DEPFLAGS = -MMD -MP

# Bison and Flex commands
BISON ?= bison
BISONFLAGS ?= -Wcounterexamples
FLEX ?= flex

# Directories
SRC_DIR = src
INCLUDE_DIR = include
OBJ_DIR = obj
TESTS_DIR = tests
GRAMMAR_DIR = grammar

CPPFLAGS += -D_POSIX_C_SOURCE=200809L
CPPFLAGS += -I$(INCLUDE_DIR)

# Files
PARSER_SRC = $(SRC_DIR)/parser.c
SCANNER_SRC = $(SRC_DIR)/lexer.c
PARSER_OBJ = $(OBJ_DIR)/parser.o
SCANNER_OBJ = $(OBJ_DIR)/lexer.o
SOURCES := $(filter-out $(PARSER_SRC) $(SCANNER_SRC), $(wildcard $(SRC_DIR)/*.c))
OBJECTS = $(patsubst $(SRC_DIR)/%.c,$(OBJ_DIR)/%.o,$(SOURCES))
ALL_OBJECTS = $(OBJECTS) $(PARSER_OBJ) $(SCANNER_OBJ)
DEPS = $(ALL_OBJECTS:.o=.d)
GENERATED = $(PARSER_SRC) $(SCANNER_SRC) \
	    $(INCLUDE_DIR)/parser.h $(INCLUDE_DIR)/lexer.h
TARGET = a8080

# Targets
.PHONY: all clean test check sanitize

all: $(TARGET)

$(TARGET): $(ALL_OBJECTS)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $^ $(LDLIBS)

$(OBJ_DIR):
	mkdir -p $@

$(OBJ_DIR)/%.o: $(SRC_DIR)/%.c | $(OBJ_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(DEPFLAGS) -c -o $@ $<

$(PARSER_OBJ): $(PARSER_SRC) | $(OBJ_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(DEPFLAGS) -c -o $@ $<

$(SCANNER_OBJ): $(SCANNER_SRC) | $(OBJ_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(DEPFLAGS) -c -o $@ $<

$(PARSER_SRC): $(GRAMMAR_DIR)/parser.y
	$(BISON) $(BISONFLAGS) -d -o $@ $<

$(SCANNER_SRC): $(GRAMMAR_DIR)/lexer.l
	$(FLEX) -o $@ $<

clean:
	rm -rf $(OBJ_DIR) $(GENERATED) $(TARGET)

# Tests
test: $(TARGET)
	@$(TESTS_DIR)/run_tests.sh

check: test

sanitize:
	$(MAKE) clean
	ASAN_OPTIONS=detect_leaks=1 $(MAKE) \
		CFLAGS="$(CSTD) $(WARNFLAGS) -O1 -g3 -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=all" \
		LDFLAGS="-fsanitize=address,undefined" test

-include $(DEPS)
