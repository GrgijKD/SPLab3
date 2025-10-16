#include <cstdio>
extern FILE* yyin;
int yyparse();

int main(int argc, char** argv) {
    if (argc > 1) yyin = fopen(argv[1], "r");
    else yyin = stdin;
    return yyparse();
}