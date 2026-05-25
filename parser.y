%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

extern int line_num;
extern int token_count;
extern FILE* yyin;
void yyerror(const char *s);
extern int yylex();
extern void print_lex_summary();

int syntax_errors = 0;
int semantic_errors = 0;

/* --- Phase 2: Symbol Table --- */
struct Symbol {
    char name[50];
    char type[20];
    int size;
    int dimension;
    int line;
    int address;
} symbol_table[100];
int sym_count = 0;
int next_address = 1000;
// eitar madhome symbol table toiiri hocche. new symbol bar bar assign hocche symbol table e.
void insert_symbol(char* name, char* type) {
    for(int i = 0; i < sym_count; i++) {
        if(strcmp(symbol_table[i].name, name) == 0) {
            printf("Semantic Error at line %d: Duplicate declaration of '%s'\n", line_num, name);
            semantic_errors++;
            return;
        }
    }
    strcpy(symbol_table[sym_count].name, name);
    strcpy(symbol_table[sym_count].type, type);
    symbol_table[sym_count].dimension = 0;
    symbol_table[sym_count].line = line_num;
    symbol_table[sym_count].address = next_address;
    
    if(strcmp(type, "int") == 0) symbol_table[sym_count].size = 4;
    else if(strcmp(type, "float") == 0) symbol_table[sym_count].size = 4;
    else if(strcmp(type, "char") == 0) symbol_table[sym_count].size = 1;
    else symbol_table[sym_count].size = 0;

    next_address += symbol_table[sym_count].size;
    sym_count++;
}

void check_declared(char* name) {
    for(int i = 0; i < sym_count; i++) {
        if(strcmp(symbol_table[i].name, name) == 0) return;
    }
    printf("Semantic Error at line %d: Undeclared variable '%s'\n", line_num, name);
    semantic_errors++;
    
    insert_symbol(name, "Unknown");
}

void print_symbol_table() {
    printf("\n---------------------------------------------------------------------------------\n");
    printf("                                SYMBOL TABLE\n");
    printf("---------------------------------------------------------------------------------\n");
    printf("Index | Identifier      | Type       | Size | Dimension | Lines | Address\n");
    printf("---------------------------------------------------------------------------------\n");
    for(int i = 0; i < sym_count; i++) {
        printf("%-5d | %-15s | %-10s | %-4d | %-9d | %-5d | %-7d\n", 
               i, symbol_table[i].name, symbol_table[i].type, 
               symbol_table[i].size, symbol_table[i].dimension, 
               symbol_table[i].line, symbol_table[i].address);
    }
}

/* --- Phase 4: Parse Tree Node Setup --- */
struct ASTNode {
    char node_type[50];
    char value[50];
    struct ASTNode *left;
    struct ASTNode *right;
    struct ASTNode *extra; 
};
// ekhane ekta ekta kore node generate hocce. x = a+b. eita generte hobe.

struct ASTNode* create_node(char* node_type, char* value, struct ASTNode* left, struct ASTNode* right) {
    struct ASTNode* node = (struct ASTNode*)malloc(sizeof(struct ASTNode));
    strcpy(node->node_type, node_type);
    strcpy(node->value, value);
    node->left = left;
    node->right = right;
    node->extra = NULL;
    return node;
}

void print_ast(struct ASTNode* node, int depth, int is_last) {
    if (!node) return;
    for (int i = 0; i < depth; i++) {
        printf("    ");
    }
    if (depth > 0) {
        printf("└── ");
    }
    if (strlen(node->value) > 0) {
        printf("[%s] => %s\n", node->node_type, node->value);
    } else {
        printf("[%s]\n", node->node_type);
    }
    print_ast(node->left, depth + 1, 0);
    print_ast(node->right, depth + 1, 0);
    if(node->extra) print_ast(node->extra, depth + 1, 1);
}

/* --- Phase 5: Intermediate Code Generation (TAC) --- */
struct TAC {
    char op[10];
    char arg1[50];
    char arg2[50];
    char result[50];
} tac_instructions[200];

int tac_count = 0;
int temp_var_count = 0;
int label_count = 0;
// parse tree er upor base kore tac generate
void generate_tac(char* op, char* arg1, char* arg2, char* result) {
    strcpy(tac_instructions[tac_count].op, op);
    strcpy(tac_instructions[tac_count].arg1, arg1);
    strcpy(tac_instructions[tac_count].arg2, arg2);
    strcpy(tac_instructions[tac_count].result, result);
    tac_count++;
}

void new_temp(char* s) {
    sprintf(s, "t%d", temp_var_count++);
}

void new_label(char* s) {
    sprintf(s, "L%d", label_count++);
}

char* build_tac(struct ASTNode* node) {
    if (!node) return "";
    
    if (strcmp(node->node_type, "NUM") == 0 || strcmp(node->node_type, "ID") == 0) {
        return node->value;
    }
    
    char* left_val = build_tac(node->left);
    char* right_val = build_tac(node->right);
    
    if (strcmp(node->node_type, "ASSIGN") == 0) {
        generate_tac("=", left_val, "", node->value);
        return node->value;
    }
    else if (strcmp(node->node_type, "ADD_ASSIGN") == 0) { // a +=b
        char temp[50];
        new_temp(temp);
        generate_tac("+", node->value, left_val, temp);
        generate_tac("=", temp, "", node->value);
        return node->value;
    }
    else if (strcmp(node->node_type, "OP") == 0) {
        char temp[50];
        new_temp(temp);
        generate_tac(node->value, left_val, right_val, temp);
        char* return_val = malloc(50);
        strcpy(return_val, temp);
        return return_val;
    }
    else if (strcmp(node->node_type, "POST_INC") == 0) {
        generate_tac("+", node->value, "1", node->value);
        return node->value;
    }
    else if (strcmp(node->node_type, "POST_DEC") == 0) {
        generate_tac("-", node->value, "1", node->value);
        return node->value;
    }
    else if (strcmp(node->node_type, "IF") == 0) {
        char label_false[50];
        new_label(label_false);
        generate_tac("IF_FALSE", left_val, "", label_false);
        build_tac(node->right);
        generate_tac("LABEL", label_false, "", "");
    }
    else if (strcmp(node->node_type, "IF_ELSE") == 0) {
        char label_false[50], label_end[50];
        new_label(label_false);
        new_label(label_end);
        generate_tac("IF_FALSE", left_val, "", label_false);
        build_tac(node->right);
        generate_tac("GOTO", label_end, "", "");
        generate_tac("LABEL", label_false, "", "");
        build_tac(node->extra);
        generate_tac("LABEL", label_end, "", "");
    }
    else if (strcmp(node->node_type, "WHILE") == 0) {
        char label_start[50], label_end[50];
        new_label(label_start);
        new_label(label_end);
        generate_tac("LABEL", label_start, "", "");
        char* cond = build_tac(node->left);
        generate_tac("IF_FALSE", cond, "", label_end);
        build_tac(node->right);
        generate_tac("GOTO", label_start, "", "");
        generate_tac("LABEL", label_end, "", "");
    }
    else if (strcmp(node->node_type, "FOR") == 0) {
        char label_start[50], label_end[50];
        new_label(label_start);
        new_label(label_end);
        build_tac(node->left); 
        generate_tac("LABEL", label_start, "", "");
        char* cond = build_tac(node->right); 
        generate_tac("IF_FALSE", cond, "", label_end);
        build_tac(node->extra->right); 
        build_tac(node->extra->left);  
        generate_tac("GOTO", label_start, "", "");
        generate_tac("LABEL", label_end, "", "");
    }
    return "";
}

void print_tac_list() {
    for(int i=0; i<tac_count; i++) {
        if (strcmp(tac_instructions[i].op, "=") == 0) {
            printf("%s = %s\n", tac_instructions[i].result, tac_instructions[i].arg1);
        } else if (strcmp(tac_instructions[i].op, "LABEL") == 0) {
            printf("%s:\n", tac_instructions[i].arg1);
        } else if (strcmp(tac_instructions[i].op, "GOTO") == 0) {
            printf("goto %s\n", tac_instructions[i].arg1);
        } else if (strcmp(tac_instructions[i].op, "IF_FALSE") == 0) {
            printf("if false %s goto %s\n", tac_instructions[i].arg1, tac_instructions[i].result);
        } else {
            printf("%s = %s %s %s\n", tac_instructions[i].result, tac_instructions[i].arg1, tac_instructions[i].op, tac_instructions[i].arg2);
        }
    }
}

/* --- Phase 6: Code Optimization Engine (Folding & DCE) --- */
struct TAC opt_tac[200]; 
int opt_count = 0;

struct ConstTable { //constant track rakhbe for constant folding.
    char name[50];
    int value;
    int is_valid;
} const_table[100];
int const_count = 0;

void set_const(char* name, int val) {
    for(int i=0; i<const_count; i++) {
        if(strcmp(const_table[i].name, name) == 0) {
            const_table[i].value = val;
            const_table[i].is_valid = 1;
            return;
        }
    }
    strcpy(const_table[const_count].name, name);
    const_table[const_count].value = val;
    const_table[const_count].is_valid = 1;
    const_count++;
}

int get_const(char* token, int* out_val) {
    if (strlen(token) == 0) return 0;
    if (isdigit(token[0]) || (token[0] == '-' && isdigit(token[1]))) {
        *out_val = atoi(token);
        return 1;
    }

    for(int i=0; i<const_count; i++) {
        if(strcmp(const_table[i].name, token) == 0 && const_table[i].is_valid) {
            *out_val = const_table[i].value;
            return 1;
        }
    }
    return 0;
}

void invalidate_var(char* name) {
    for(int i=0; i<const_count; i++) {
        if(strcmp(const_table[i].name, name) == 0) {
            const_table[i].is_valid = 0;
        }
    }
}

void optimize_code() {
    struct TAC temp_tac[200];
    int temp_count = 0;
    const_count = 0;

    // পাস ১: Constant Propagation & Constant Folding
    for(int i = 0; i < tac_count; i++) {
        struct TAC t = tac_instructions[i];

        if (strcmp(t.op, "LABEL") == 0 || strcmp(t.op, "GOTO") == 0) {
            temp_tac[temp_count++] = t;
            continue;
        }

        int val1, val2;
        int is_arg1_const = get_const(t.arg1, &val1);
        int is_arg2_const = get_const(t.arg2, &val2);

        // folding Mechanism
        if (strcmp(t.op, "+") == 0 || strcmp(t.op, "-") == 0 || strcmp(t.op, "*") == 0 || strcmp(t.op, "/") == 0) {
            if (is_arg1_const && is_arg2_const) {
                int res = 0;
                if (strcmp(t.op, "+") == 0) res = val1 + val2;
                if (strcmp(t.op, "-") == 0) res = val1 - val2;
                if (strcmp(t.op, "*") == 0) res = val1 * val2;
                if (strcmp(t.op, "/") == 0 && val2 != 0) res = val1 / val2;

                strcpy(t.op, "=");
                sprintf(t.arg1, "%d", res);
                strcpy(t.arg2, "");
                set_const(t.result, res);
            } else {
                if (is_arg1_const) sprintf(t.arg1, "%d", val1);
                if (is_arg2_const) sprintf(t.arg2, "%d", val2);
                invalidate_var(t.result);
            }
        }
        else if (strcmp(t.op, "=") == 0) {
            if (is_arg1_const) {
                sprintf(t.arg1, "%d", val1);
                set_const(t.result, val1);
            } else {
                invalidate_var(t.result);
            }
        }
        else {
            if (is_arg1_const) sprintf(t.arg1, "%d", val1);
            if (is_arg2_const) sprintf(t.arg2, "%d", val2);
        }

        temp_tac[temp_count++] = t;
    }

    // Dead Code Elimination (DCE)
    int used[200] = {0};
    for(int i = 0; i < temp_count; i++) {
        if (temp_tac[i].result[0] != 't' || strcmp(temp_tac[i].op, "IF_FALSE") == 0 || 
            strcmp(temp_tac[i].op, "GOTO") == 0 || strcmp(temp_tac[i].op, "LABEL") == 0) {
            used[i] = 1;
            continue;
        }
        for(int j = i + 1; j < temp_count; j++) {
            if (strcmp(temp_tac[j].arg1, temp_tac[i].result) == 0 || 
                strcmp(temp_tac[j].arg2, temp_tac[i].result) == 0) {
                used[i] = 1;
                break;
            }
        }
    }

    opt_count = 0;
    for(int i = 0; i < temp_count; i++) {
        if (used[i]) {
            opt_tac[opt_count++] = temp_tac[i];
        }
    }
}

void print_optimized_tac() {
    for(int i=0; i<opt_count; i++) {
        if (strcmp(opt_tac[i].op, "=") == 0) {
            printf("%s = %s\n", opt_tac[i].result, opt_tac[i].arg1);
        } else if (strcmp(opt_tac[i].op, "LABEL") == 0) {
            printf("%s:\n", opt_tac[i].arg1);
        } else if (strcmp(opt_tac[i].op, "GOTO") == 0) {
            printf("goto %s\n", opt_tac[i].arg1);
        } else if (strcmp(opt_tac[i].op, "IF_FALSE") == 0) {
            printf("if false %s goto %s\n", opt_tac[i].arg1, opt_tac[i].result);
        } else {
            printf("%s = %s %s %s\n", opt_tac[i].result, opt_tac[i].arg1, opt_tac[i].op, opt_tac[i].arg2);
        }
    }
}

/* --- Phase 7: Target 8086 Assembly Code Generation (Register-Allocated) --- */
void generate_assembly() {
    printf("\n---------------------------------------------------------------\n");
    printf("                    8086 ASSEMBLY CODE GENERATION\n");
    printf("---------------------------------------------------------------\n");

    printf(".MODEL SMALL\n.STACK 100H\n.DATA\n");

    for(int i = 0; i < sym_count; i++) {
        if (strcmp(symbol_table[i].type, "Unknown") != 0 && symbol_table[i].name[0] != 't') {
            printf("    %-10s DW ?\n", symbol_table[i].name);
        }
    }
    
    printf(".CODE\nMAIN PROC\n");
    printf("    MOV AX, @DATA\n    MOV DS, AX\n\n");

    char t_map[100][10]; // t_map[temp_num] = "BX", "CX", "DX" etc.
    for(int i=0; i<100; i++) strcpy(t_map[i], "");

    #define GET_OPERAND(token, output) { \
        if(token[0] == 't' && isdigit(token[1])) { \
            int t_idx = atoi(token + 1); \
            strcpy(output, t_map[t_idx]); \
        } else { \
            strcpy(output, token); \
        } \
    }

    int reg_pool_index = 0;
    char* reg_pool[] = {"BX", "CX", "DX"}; // AX general operations er jonno dedicated

    for(int i=0; i<opt_count; i++) {
        struct TAC t = opt_tac[i];
        char src1[50], src2[50];
        
        GET_OPERAND(t.arg1, src1);
        GET_OPERAND(t.arg2, src2);

        // 1. ASSIGNMENT OPERATION (=)
        if (strcmp(t.op, "=") == 0) {
            printf("    MOV AX, %s\n", src1);
            if (t.result[0] == 't') {
                // If storing into a temporary variable, assign a hardware register
                int t_idx = atoi(t.result + 1);
                char* assigned_reg = reg_pool[reg_pool_index % 3];
                strcpy(t_map[t_idx], assigned_reg);
                printf("    MOV %s, AX\n", assigned_reg);
                reg_pool_index++;
            } else {
                // Storing into real variable (e.g., x, y, count)
                printf("    MOV %s, AX\n", t.result);
            }
        } 
        
        // 2. ARITHMETIC ADDITION (+)
        else if (strcmp(t.op, "+") == 0) {
            printf("    MOV AX, %s\n", src1);
            printf("    ADD AX, %s\n", src2);
            if (t.result[0] == 't') {
                int t_idx = atoi(t.result + 1);
                char* assigned_reg = reg_pool[reg_pool_index % 3];
                strcpy(t_map[t_idx], assigned_reg);
                printf("    MOV %s, AX\n", assigned_reg);
                reg_pool_index++;
            } else {
                printf("    MOV %s, AX\n", t.result);
            }
        } 
        
        // 3. ARITHMETIC SUBTRACTION (-)
        else if (strcmp(t.op, "-") == 0) {
            printf("    MOV AX, %s\n", src1);
            printf("    SUB AX, %s\n", src2);
            if (t.result[0] == 't') {
                int t_idx = atoi(t.result + 1);
                char* assigned_reg = reg_pool[reg_pool_index % 3];
                strcpy(t_map[t_idx], assigned_reg);
                printf("    MOV %s, AX\n", assigned_reg);
                reg_pool_index++;
            } else {
                printf("    MOV %s, AX\n", t.result);
            }
        } 
        
        // 4. ARITHMETIC MULTIPLICATION (*)
        else if (strcmp(t.op, "*") == 0) {
            printf("    MOV AX, %s\n", src1);
            // 8086 MUL requires operand in a register (like CX or BX), not immediate constant
            printf("    MOV CX, %s\n", src2);
            printf("    MUL CX\n"); // AX = AX * CX
            if (t.result[0] == 't') {
                int t_idx = atoi(t.result + 1);
                char* assigned_reg = reg_pool[reg_pool_index % 3];
                strcpy(t_map[t_idx], assigned_reg);
                printf("    MOV %s, AX\n", assigned_reg);
                reg_pool_index++;
            } else {
                printf("    MOV %s, AX\n", t.result);
            }
        } 
        
        // 5. ARITHMETIC DIVISION (/)
        else if (strcmp(t.op, "/") == 0) {
            printf("    MOV AX, %s\n", src1);
            printf("    CWD\n");
            printf("    MOV CX, %s\n", src2);
            printf("    DIV CX\n"); // AX = DX:AX / CX
            if (t.result[0] == 't') {
                int t_idx = atoi(t.result + 1);
                char* assigned_reg = reg_pool[reg_pool_index % 3];
                strcpy(t_map[t_idx], assigned_reg);
                printf("    MOV %s, AX\n", assigned_reg);
                reg_pool_index++;
            } else {
                printf("    MOV %s, AX\n", t.result);
            }
        } 
        
        // 6. CONTROL FLOW: LABELS
        else if (strcmp(t.op, "LABEL") == 0) {
            printf("%s:\n", t.arg1);
        } 
        
        // 7. CONTROL FLOW: UNCONDITIONAL JUMP
        else if (strcmp(t.op, "GOTO") == 0) {
            printf("    JMP %s\n", t.arg1);
        } 
        
        // 8. CONTROL FLOW: CONDITIONAL JUMP (IF_FALSE)
        else if (strcmp(t.op, "IF_FALSE") == 0) {
            printf("    MOV AX, %s\n", src1);
            printf("    CMP AX, 0\n");
            printf("    JE %s\n", t.result); 
        }
    }
    
    // Standard Exit Code for 8086 Program
    printf("\n    MOV AH, 4CH\n    INT 21H\nMAIN ENDP\nEND MAIN\n");
}
%}

%union {
    char* str;
    struct ASTNode* node;
}

%token <str> INT FLOAT CHAR ID NUM STRING_LITERAL
%token IF ELSE FOR WHILE RETURN PRINTF INC DEC ADD_ASSIGN EQ NE LE GE
%type <node> program functions function body statements statement declaration assignment expression condition loop_stmt

%right '=' ADD_ASSIGN
%left EQ NE LE GE '<' '>'
%left '+' '-'
%left '*' '/'

%%

program:
    functions { 
        printf("\n---------------------------------------------------------------\n");
        printf("                        PARSE TREE\n");
        printf("---------------------------------------------------------------\n");
        print_ast($1, 0, 1); 
        build_tac($1);
    }
    ;

functions:
    function { $$ = $1; }
    | functions function { $$ = create_node("FUNCTIONS", "", $1, $2); }
    ;

function:
    INT ID '(' ')' '{' body '}' { 
        $$ = create_node("Function", $2, $6, NULL); 
    }
    ;

body:
    statements { $$ = $1; }
    ;

statements:
    statement { $$ = $1; }
    | statements statement { $$ = create_node("STATEMENTS", "", $1, $2); }
    ;

statement:
    declaration ';' { $$ = $1; }
    | declaration   { printf("Syntax Error at line %d: Missing ';'\n", line_num-1); syntax_errors++; $$ = $1; } 
    | assignment ';'  { $$ = $1; }
    | assignment      { printf("Syntax Error at line %d: Missing ';'\n", line_num); syntax_errors++; $$ = $1; }   
    | ID ';'          { check_declared($1); $$ = create_node("ID_STMT", $1, NULL, NULL); } 
    | loop_stmt       { $$ = $1; }
    | IF '(' condition ')' '{' statements '}' { 
        $$ = create_node("IF", "", $3, $6); 
    }
    | IF '(' condition ')' '{' statements '}' ELSE '{' statements '}' { 
        struct ASTNode* iff = create_node("IF_ELSE", "", $3, $6);
        iff->extra = $10;
        $$ = iff;
    }
    | PRINTF '(' STRING_LITERAL ',' '&' ID ')' ';' { 
        check_declared($6);
        $$ = create_node("PRINTF", $6, NULL, NULL); 
    }
    | ID INC ';' { 
        check_declared($1);
        $$ = create_node("POST_INC", $1, NULL, NULL); 
    }
    | ID DEC ';' { 
        check_declared($1);
        $$ = create_node("POST_DEC", $1, NULL, NULL); 
    }
    | RETURN expression ';' { $$ = create_node("RETURN", "", $2, NULL); }
    | error ';' { yyerrok; struct ASTNode* errNode = create_node("ERROR_STMT", "", NULL, NULL); $$ = errNode; }
    ;

declaration:
    INT ID { insert_symbol($2, "int"); $$ = create_node("DECLARATION", $2, NULL, NULL); }
    | FLOAT ID { insert_symbol($2, "float"); $$ = create_node("DECLARATION", $2, NULL, NULL); }
    | CHAR ID { insert_symbol($2, "char"); $$ = create_node("DECLARATION", $2, NULL, NULL); }
    | INT ID '=' expression { 
        insert_symbol($2, "int"); 
        $$ = create_node("ASSIGN", $2, $4, NULL); 
    }
    ;

assignment:
    ID '=' expression { 
        check_declared($1); 
        $$ = create_node("ASSIGN", $1, $3, NULL); 
    }
    | ID ADD_ASSIGN expression {
        check_declared($1);
        $$ = create_node("ADD_ASSIGN", $1, $3, NULL);
    }
    ;

expression:
    NUM { $$ = create_node("NUM", $1, NULL, NULL); }
    | ID  { check_declared($1); $$ = create_node("ID", $1, NULL, NULL); }
    | expression '+' expression { $$ = create_node("OP", "+", $1, $3); }
    | expression '-' expression { $$ = create_node("OP", "-", $1, $3); }
    | expression '*' expression { $$ = create_node("OP", "*", $1, $3); }
    | expression '/' expression { $$ = create_node("OP", "/", $1, $3); }
    ;

condition:
    expression LE expression { $$ = create_node("OP", "<=", $1, $3); }
    | expression GE expression { $$ = create_node("OP", ">=", $1, $3); }
    | expression EQ expression { $$ = create_node("OP", "==", $1, $3); }
    | expression NE expression { $$ = create_node("OP", "!=", $1, $3); }
    | expression '<' expression { $$ = create_node("OP", "<", $1, $3); }
    | expression '>' expression { $$ = create_node("OP", ">", $1, $3); }
    ;

loop_stmt:
    WHILE '(' condition ')' '{' statements '}' { 
        $$ = create_node("WHILE", "", $3, $6); 
    }
    | FOR '(' declaration ';' condition ';' ID INC ')' '{' statements '}' {
        struct ASTNode* forNode = create_node("FOR", "", $3, $5);
        struct ASTNode* incNode = create_node("POST_INC", $7, NULL, NULL);
        struct ASTNode* configNode = create_node("FOR_CFG", "", incNode, $11);
        forNode->extra = configNode;
        $$ = forNode;
    }
    ;

%%

void yyerror(const char *s) {
    syntax_errors++;
}

int main(int argc, char *argv[]) {
    if (argc > 1) {
        FILE *file = fopen(argv[1], "r");
        if (!file) {
            printf("Error: Could not open file %s\n", argv[1]);
            return 1;
        }
        yyin = file; 
    } else {
        printf("No input file specified. Waiting for standard input...\n");
    }

    printf("---------------------------------------------------------------\n");
    printf("                        LEXICAL ANALYSIS\n");
    printf("---------------------------------------------------------------\n");
    printf("Token Name       Type       | Value     | Line\n");
    printf("---------------------------------------------------------------\n");
    
    yyparse();
    
    print_lex_summary();
    print_symbol_table();
    
    printf("\n===============================================================\n");
    printf("               SYNTAX & SEMANTIC ANALYSIS SUMMARY\n");
    printf("===============================================================\n");
    printf("Total Tokens   : %d\n", token_count);
    printf("Syntax Errors  : %d\n", syntax_errors);
    printf("Semantic Errors: %d\n", semantic_errors);
    if(syntax_errors == 0 && semantic_errors == 0) {
        printf("STATUS         : Passed Analysis [no errors!]\n");
    } else {
        printf("STATUS         : Failed Analysis [errors found but handled gracefully]\n");
    }
    
    printf("\n---------------------------------------------------------------\n");
    printf("          INTERMEDIATE CODE GENERATION (Three Address Code)\n");
    printf("---------------------------------------------------------------\n");
    print_tac_list();
    
    printf("\n---------------------------------------------------------------\n");
    printf("                        CODE OPTIMIZATION\n");
    printf("---------------------------------------------------------------\n");
    printf("BEFORE OPTIMIZATION:\n");
    print_tac_list();
    optimize_code();
    printf("\nAFTER OPTIMIZATION (Constant Folding & DCE applied):\n");
    print_optimized_tac();
    
    generate_assembly();
    
    return 0;
}