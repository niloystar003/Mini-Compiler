%{
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "parser.tab.h"

int line_num = 1;
int token_count = 0;

// Unique item collection trackers for summaries
char kw_list[100][50];  int kw_cnt = 0;
char id_list[100][50];  int id_cnt = 0;
char const_list[100][50]; int const_cnt = 0;
char arith_list[100][50]; int arith_cnt = 0;
char log_list[100][50];   int log_cnt = 0;
char punct_list[100][50]; int punct_cnt = 0;
char paren_list[100][50]; int paren_cnt = 0;

void add_to_list(char list[100][50], int *cnt, const char *val) {
    for(int i=0; i < *cnt; i++) {
        if(strcmp(list[i], val) == 0) return;
    }
    strcpy(list[*cnt], val);
    (*cnt)++;
}

void print_token(const char* name, const char* type) {
    token_count++;
    printf("Tok %-5d: %-15s | %-10s | %d\n", token_count, name, type, line_num);
}
%}

%option noyywrap

%%
[ \t\r]                 ; /* Skip Whitespaces and Windows CR */
\n                      { line_num++; }

"int"                   { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); yylval.str = strdup(yytext); return INT; }
"float"                 { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); yylval.str = strdup(yytext); return FLOAT; }
"char"                  { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); yylval.str = strdup(yytext); return CHAR; }
"if"                    { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); return IF; }
"else"                  { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); return ELSE; }
"for"                   { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); return FOR; }
"while"                 { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); return WHILE; }
"return"                { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); return RETURN; }
"printf"                { print_token("keyword", yytext); add_to_list(kw_list, &kw_cnt, yytext); return PRINTF; }

[a-zA-Z_][a-zA-Z0-9_]*  { print_token("identifier", yytext); add_to_list(id_list, &id_cnt, yytext); yylval.str = strdup(yytext); return ID; }
[0-9]+\.[0-9]+          { print_token("constant", yytext); add_to_list(const_list, &const_cnt, yytext); yylval.str = strdup(yytext); return NUM; }
[0-9]+                  { print_token("constant", yytext); add_to_list(const_list, &const_cnt, yytext); yylval.str = strdup(yytext); return NUM; }
\"(\\.|[^"\\])*\"       { print_token("constant", yytext); add_to_list(const_list, &const_cnt, yytext); yylval.str = strdup(yytext); return STRING_LITERAL; }

"+"                     { print_token("arithmetic op", yytext); add_to_list(arith_list, &arith_cnt, yytext); return '+'; }
"-"                     { print_token("arithmetic op", yytext); add_to_list(arith_list, &arith_cnt, yytext); return '-'; }
"*"                     { print_token("arithmetic op", yytext); add_to_list(arith_list, &arith_cnt, yytext); return '*'; }
"/"                     { print_token("arithmetic op", yytext); add_to_list(arith_list, &arith_cnt, yytext); return '/'; }
"="                     { print_token("punctuation", yytext); add_to_list(punct_list, &punct_cnt, yytext); return '='; }

"++"                    { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return INC; }
"--"                    { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return DEC; }
"+="                    { print_token("arithmetic op", yytext); add_to_list(arith_list, &arith_cnt, yytext); return ADD_ASSIGN; }
"=="                    { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return EQ; }
"!="                    { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return NE; }
"<="                    { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return LE; }
">="                    { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return GE; }
"<"                     { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return '<'; }
">"                     { print_token("logical op", yytext); add_to_list(log_list, &log_cnt, yytext); return '>'; }

";"                     { print_token("punctuation", yytext); add_to_list(punct_list, &punct_cnt, yytext); return ';'; }
","                     { print_token("punctuation", yytext); add_to_list(punct_list, &punct_cnt, yytext); return ','; }
"&"                     { print_token("punctuation", yytext); add_to_list(punct_list, &punct_cnt, yytext); return '&'; }

"("                     { print_token("parenthesis", yytext); add_to_list(paren_list, &paren_cnt, yytext); return '('; }
")"                     { print_token("parenthesis", yytext); add_to_list(paren_list, &paren_cnt, yytext); return ')'; }
"{"                     { print_token("parenthesis", yytext); add_to_list(paren_list, &paren_cnt, yytext); return '{'; }
"}"                     { print_token("parenthesis", yytext); add_to_list(paren_list, &paren_cnt, yytext); return '}'; }

.                       { printf("Lexical Error at line %d: Unknown character '%s'\n", line_num, yytext); }
%%

void print_lex_summary() {
    printf("\nTOKENS LIST:\n");
    printf("1. Keywords: { "); for(int i=0; i<kw_cnt; i++) printf("%s ", kw_list[i]); printf("}\n");
    printf("2. Identifiers: { "); for(int i=0; i<id_cnt; i++) printf("%s ", id_list[i]); printf("}\n");
    printf("3. Constants: { "); for(int i=0; i<const_cnt; i++) printf("%s ", const_list[i]); printf("}\n");
    printf("4. Arithmetic Operators: { "); for(int i=0; i<arith_cnt; i++) printf("%s ", arith_list[i]); printf("}\n");
    printf("5. Logical Operators: { "); for(int i=0; i<log_cnt; i++) printf("%s ", log_list[i]); printf("}\n");
    printf("6. Punctuation: { "); for(int i=0; i<punct_cnt; i++) printf("%s ", punct_list[i]); printf("}\n");
    printf("7. Parenthesis: { "); for(int i=0; i<paren_cnt; i++) printf("%s ", paren_list[i]); printf("}\n");
}