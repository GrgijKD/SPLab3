%{
#include <cstdio>
#include <cstdlib>
#include <cstring>

extern int yylex();
extern int yylineno;
void yyerror(const char* s);

// Структури для AST (абстрактного синтаксичного дерева)
typedef struct ASTNode {
    char* type;
    char* value;
    struct ASTNode* left;
    struct ASTNode* right;
    struct ASTNode* extra;
} ASTNode;

ASTNode* createNode(const char* type, const char* value, ASTNode* left, ASTNode* right, ASTNode* extra) {
    ASTNode* node = (ASTNode*)malloc(sizeof(ASTNode));
    node->type = _strdup(type);
    node->value = value ? _strdup(value) : NULL;
    node->left = left;
    node->right = right;
    node->extra = extra;
    return node;
}

void printAST(ASTNode* node, int depth) {
    if (!node) return;
    for (int i = 0; i < depth; i++) printf("  ");
    printf("%s", node->type);
    if (node->value) printf(": %s", node->value);
    printf("\n");
    printAST(node->left, depth + 1);
    printAST(node->right, depth + 1);
    printAST(node->extra, depth + 1);
}

void generateCode(ASTNode* node);
%}

%union {
    int num;
    char* str;
    struct ASTNode* node;
}

%token <str> ID
%token <num> NUMBER
%token INT FLOAT RETURN IF ELSE WHILE
%token PLUS MINUS MUL DIV ASSIGN
%token SEMICOLON LPAREN RPAREN LBRACE RBRACE COMMA

%type <node> program declaration_list declaration
%type <node> var_declaration fun_declaration
%type <node> type_specifier params param_list param
%type <node> compound_stmt local_declarations statement_list
%type <node> statement expression_stmt selection_stmt iteration_stmt
%type <node> return_stmt expression var simple_expression
%type <node> additive_expression term factor call args arg_list

%left PLUS MINUS
%left MUL DIV
%right ASSIGN

%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%start program

%%

program
    : declaration_list
        { 
            $$ = $1;
            printf("=== Parsing successful ===\n");
            printAST($$, 0);
            printf("\n=== Generated Code ===\n");
            generateCode($$);
        }
    ;

declaration_list
    : declaration_list declaration
        { $$ = createNode("DECL_LIST", NULL, $1, $2, NULL); }
    | declaration
        { $$ = $1; }
    ;

declaration
    : var_declaration
        { $$ = $1; }
    | fun_declaration
        { $$ = $1; }
    ;

var_declaration
    : type_specifier ID SEMICOLON
        { $$ = createNode("VAR_DECL", $2, $1, NULL, NULL); }
    | type_specifier ID ASSIGN expression SEMICOLON
        { $$ = createNode("VAR_DECL_INIT", $2, $1, $4, NULL); }
    ;

type_specifier
    : INT
        { $$ = createNode("TYPE", "int", NULL, NULL, NULL); }
    | FLOAT
        { $$ = createNode("TYPE", "float", NULL, NULL, NULL); }
    ;

fun_declaration
    : type_specifier ID LPAREN params RPAREN compound_stmt
        { $$ = createNode("FUN_DECL", $2, $1, $4, $6); }
    ;

params
    : param_list
        { $$ = $1; }
    | /* empty */
        { $$ = NULL; }
    ;

param_list
    : param_list COMMA param
        { $$ = createNode("PARAM_LIST", NULL, $1, $3, NULL); }
    | param
        { $$ = $1; }
    ;

param
    : type_specifier ID
        { $$ = createNode("PARAM", $2, $1, NULL, NULL); }
    ;

compound_stmt
    : LBRACE local_declarations statement_list RBRACE
        { $$ = createNode("COMPOUND", NULL, $2, $3, NULL); }
    ;

local_declarations
    : local_declarations var_declaration
        { $$ = createNode("LOCAL_DECLS", NULL, $1, $2, NULL); }
    | /* empty */
        { $$ = NULL; }
    ;

statement_list
    : statement_list statement
        { $$ = createNode("STMT_LIST", NULL, $1, $2, NULL); }
    | /* empty */
        { $$ = NULL; }
    ;

statement
    : expression_stmt
        { $$ = $1; }
    | compound_stmt
        { $$ = $1; }
    | selection_stmt
        { $$ = $1; }
    | iteration_stmt
        { $$ = $1; }
    | return_stmt
        { $$ = $1; }
    ;

expression_stmt
    : expression SEMICOLON
        { $$ = createNode("EXPR_STMT", NULL, $1, NULL, NULL); }
    | SEMICOLON
        { $$ = NULL; }
    ;

selection_stmt
    : IF LPAREN expression RPAREN statement %prec LOWER_THAN_ELSE
        { $$ = createNode("IF", NULL, $3, $5, NULL); }
    | IF LPAREN expression RPAREN statement ELSE statement
        { $$ = createNode("IF_ELSE", NULL, $3, $5, $7); }
    ;

iteration_stmt
    : WHILE LPAREN expression RPAREN statement
        { $$ = createNode("WHILE", NULL, $3, $5, NULL); }
    ;

return_stmt
    : RETURN SEMICOLON
        { $$ = createNode("RETURN", NULL, NULL, NULL, NULL); }
    | RETURN expression SEMICOLON
        { $$ = createNode("RETURN", NULL, $2, NULL, NULL); }
    ;

expression
    : var ASSIGN expression
        { $$ = createNode("ASSIGN", NULL, $1, $3, NULL); }
    | simple_expression
        { $$ = $1; }
    ;

var
    : ID
        { $$ = createNode("VAR", $1, NULL, NULL, NULL); }
    ;

simple_expression
    : additive_expression
        { $$ = $1; }
    ;

additive_expression
    : additive_expression PLUS term
        { $$ = createNode("PLUS", NULL, $1, $3, NULL); }
    | additive_expression MINUS term
        { $$ = createNode("MINUS", NULL, $1, $3, NULL); }
    | term
        { $$ = $1; }
    ;

term
    : term MUL factor
        { $$ = createNode("MUL", NULL, $1, $3, NULL); }
    | term DIV factor
        { $$ = createNode("DIV", NULL, $1, $3, NULL); }
    | factor
        { $$ = $1; }
    ;

factor
    : LPAREN expression RPAREN
        { $$ = $2; }
    | var
        { $$ = $1; }
    | call
        { $$ = $1; }
    | NUMBER
        { 
            char buf[32];
            sprintf(buf, "%d", $1);
            $$ = createNode("NUMBER", buf, NULL, NULL, NULL); 
        }
    ;

call
    : ID LPAREN args RPAREN
        { $$ = createNode("CALL", $1, $3, NULL, NULL); }
    ;

args
    : arg_list
        { $$ = $1; }
    | /* empty */
        { $$ = NULL; }
    ;

arg_list
    : arg_list COMMA expression
        { $$ = createNode("ARG_LIST", NULL, $1, $3, NULL); }
    | expression
        { $$ = $1; }
    ;

%%

void yyerror(const char* s) {
    fprintf(stderr, "Parse error: %s\n", s);
}

int yywrap() {
    return 1;
}

// Генерація коду (спрощена версія для демонстрації)
void generateCode(ASTNode* node) {
    if (!node) return;
    
    if (strcmp(node->type, "VAR_DECL") == 0) {
        generateCode(node->left);
        printf(" %s;\n", node->value);
    }
    else if (strcmp(node->type, "VAR_DECL_INIT") == 0) {
        generateCode(node->left);
        printf(" %s = ", node->value);
        generateCode(node->right);
        printf(";\n");
    }
    else if (strcmp(node->type, "FUN_DECL") == 0) {
        generateCode(node->left);
        printf(" %s(", node->value);
        generateCode(node->right);
        printf(") ");
        generateCode(node->extra);
        printf("\n");
    }
    else if (strcmp(node->type, "TYPE") == 0) {
        printf("%s", node->value);
    }
    else if (strcmp(node->type, "PARAM") == 0) {
        generateCode(node->left);
        printf(" %s", node->value);
    }
    else if (strcmp(node->type, "PARAM_LIST") == 0) {
        generateCode(node->left);
        printf(", ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "COMPOUND") == 0) {
        printf("{\n");
        generateCode(node->left);
        generateCode(node->right);
        printf("}\n");
    }
    else if (strcmp(node->type, "EXPR_STMT") == 0) {
        generateCode(node->left);
        printf(";\n");
    }
    else if (strcmp(node->type, "ASSIGN") == 0) {
        generateCode(node->left);
        printf(" = ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "PLUS") == 0) {
        generateCode(node->left);
        printf(" + ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "MINUS") == 0) {
        generateCode(node->left);
        printf(" - ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "MUL") == 0) {
        generateCode(node->left);
        printf(" * ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "DIV") == 0) {
        generateCode(node->left);
        printf(" / ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "VAR") == 0) {
        printf("%s", node->value);
    }
    else if (strcmp(node->type, "NUMBER") == 0) {
        printf("%s", node->value);
    }
    else if (strcmp(node->type, "CALL") == 0) {
        printf("%s(", node->value);
        generateCode(node->left);
        printf(")");
    }
    else if (strcmp(node->type, "ARG_LIST") == 0) {
        generateCode(node->left);
        printf(", ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "RETURN") == 0) {
        printf("return");
        if (node->left) {
            printf(" ");
            generateCode(node->left);
        }
        printf(";\n");
    }
    else if (strcmp(node->type, "IF") == 0) {
        printf("if (");
        generateCode(node->left);
        printf(") ");
        generateCode(node->right);
    }
    else if (strcmp(node->type, "IF_ELSE") == 0) {
        printf("if (");
        generateCode(node->left);
        printf(") ");
        generateCode(node->right);
        printf(" else ");
        generateCode(node->extra);
    }
    else if (strcmp(node->type, "WHILE") == 0) {
        printf("while (");
        generateCode(node->left);
        printf(") ");
        generateCode(node->right);
    }
    else {
        generateCode(node->left);
        generateCode(node->right);
        generateCode(node->extra);
    }
}