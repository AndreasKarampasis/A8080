#ifndef __UTILS_H__
#define __UTILS_H__

#include <stdbool.h>

struct _parser_context;

/**
 * @brief Inserts an unresolved label into the parser context.
 *
 * This function stores an unresolved label and its corresponding index (in the instruction list)
 * in the parser context. If the list has reached its capacity, it is expanded.
 *
 * @param ctx The parser context that owns the unresolved label list.
 * @param label The unresolved label to be inserted.
 * @param index The index of the instruction where the label was encountered.
 * @param line The source line where the label was used.
 *
 * @return true on success, false if memory allocation fails.
 */
bool unresolved_insert(struct _parser_context *ctx, const char *label, const unsigned int index,
		       const unsigned int line);

/**
 * @brief Resolves and patches all unresolved labels using the symbol table.
 *
 * This function iterates through all unresolved labels stored in the parser context, checks if each
 * label is defined in the symbol table, and patches the corresponding instructions with the correct
 * label values. If an unresolved label is not found, an error message is displayed and the parser
 * context's error count is incremented.
 *
 * @param ctx The parser context containing the symbol table and instruction list.
 */
void patch_unresolved_labels(struct _parser_context *ctx);

#endif
