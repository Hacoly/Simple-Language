%{
#include <stdio.h>
#include <stdlib.h>
#include "gvlogo.tab.h"

extern void yyerror(const char* s);
%}

%%


[ \t\r]+			                ;
\r\n                                { return SEP; }
\n                                  { return SEP; }


[pP][eE][nN][uU][pP]                { return PENUP; }
[pP][eE][nN][dD][oO][wW][nN]        { return PENDOWN; }
[pP][rR][iI][nN][tT]                { return PRINT; }
[sS][aA][vV][eE]                    { return SAVE; }
[cC][hH][aA][nN][gG][eE][_][Cc][Oo][Ll][Oo][Rr] { return CHANGE_COLOR; }
[cC][oO][lL][oO][rR]                { return COLOR; }
[cC][lL][eE][aA][rR]                { return CLEAR; }
[tT][uU][rR][nN]                    { return TURN; }
[mM][oO][vV][eE]                    { return MOVE; }
[gG][oO][tT][oO]                    { return GOTO; }
[wW][hH][eE][rR][eE]                { return WHERE; }
[Ee][Nn][Dd]                        { return END; }

"="                                 { return EQUALS; }
"+"                                 { return PLUS; }
"-"                                 { return SUB; }
"*"                                 { return MULT; }
"/"                                 { return DIV; }
;                                   { return SEP; }

[0-9]+\.[0-9]+                      { yylval.f = atof(yytext); return NUMBER; }
[0-9]+                              { yylval.f = atof(yytext); return NUMBER; }

\$[A-Za-z]                          { yylval.c = yytext[1]; return VARIABLE; }

.			{ yyerror("Lexing Syntax error.\n"); } 

%%

int yywrap(void) {
    return 1;
}