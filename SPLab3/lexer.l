%{
#include "parser.tab.h"
#include <cstring>
#include <cstdlib>
void yyerror(const char* s);
%}

%option noyywrap

DIGIT   [0-9]
ID      [a-zA-Z_][a-zA-Z0-9_]*
%%

"int"           { return INT; }
"float"         { return FLOAT; }
"return"        { return RETURN; }
"if"            { return IF; }
"else"          { return ELSE; }
"while"         { return WHILE; }

{ID}            { yylval.str = _strdup(yytext); return ID; }
{DIGIT}+        { yylval.num = atoi(yytext); return NUMBER; }

"+"             { return PLUS; }
"-"             { return MINUS; }
"*"             { return MUL; }
"/"             { return DIV; }
"="             { return ASSIGN; }
";"             { return SEMICOLON; }
"("             { return LPAREN; }
")"             { return RPAREN; }
"{"             { return LBRACE; }
"}"             { return RBRACE; }
","             { return COMMA; }

[ \t\n]+        { /* пропуск пробілів */ }

.               { printf("Unknown character: %s\n", yytext); }

%%