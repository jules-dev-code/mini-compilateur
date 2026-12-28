
CC = gcc
CFLAGS = -Wall -Wextra -g -Isrc
FLEX = flex
BISON = bison

SRC_DIR = src
BUILD_DIR = build
TARGET = compilateur
LEX_DEMO = lex_demo

.PHONY: all clean test

all: $(TARGET)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BUILD_DIR)/parser.tab.c $(BUILD_DIR)/parser.tab.h: $(SRC_DIR)/parser.y | $(BUILD_DIR)
	$(BISON) -d -o $(BUILD_DIR)/parser.tab.c $(SRC_DIR)/parser.y

$(BUILD_DIR)/lex.yy.c: $(SRC_DIR)/lexer.l $(BUILD_DIR)/parser.tab.h | $(BUILD_DIR)
	$(FLEX) -o $(BUILD_DIR)/lex.yy.c $(SRC_DIR)/lexer.l

$(TARGET): $(BUILD_DIR)/parser.tab.c $(BUILD_DIR)/lex.yy.c $(SRC_DIR)/symbol_table.c
	$(CC) $(CFLAGS) -DPARSER_H $(BUILD_DIR)/parser.tab.c $(BUILD_DIR)/lex.yy.c $(SRC_DIR)/symbol_table.c -o $(TARGET)

clean:
	rm -rf $(BUILD_DIR) $(TARGET) $(LEX_DEMO)

test: $(TARGET)
	./$(TARGET) < tests/valides/01_gestion_notes.algo
