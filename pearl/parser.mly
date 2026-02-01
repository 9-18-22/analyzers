/* parser.mly */
%{
open Ast
%}

/* === 토큰 정의 (Lexer에서 넘어오는 조각들) === */
%token <int> INT             /* 정수 값 */
%token <string> ID           /* 식별자 (이름) */
%token INPUT OUTPUT IF ELSE WHILE VAR RETURN ALLOC NULL /* 키워드 */
%token PLUS MINUS TIMES DIV GT EQ ASSIGN  /* 연산자 */
%token LPAREN RPAREN LBRACE RBRACE SEMI COMMA DOT COLON AMPERSAND /* 기호 */
%token EOF                   /* 파일 끝 */

/* === 연산자 우선순위 (아래로 갈수록 높음) === */
/* 문법 충돌(Shift/Reduce)을 방지하기 위해 필수적입니다 */
%right ASSIGN             /* a = b = c 는 오른쪽부터 계산 (a = (b = c)) */
%nonassoc GT EQ           /* 비교 연산자는 연이어 쓸 수 없음 (a > b > c 불가) */
%left PLUS MINUS          /* 덧셈, 뺄셈은 왼쪽부터 */
%left TIMES DIV           /* 곱셈, 나눗셈은 덧셈보다 먼저 */
%nonassoc PREC_UNARY      /* 가상의 우선순위: *, &, alloc 같은 단항 연산자용 */
%nonassoc DOT             /* . (점)은 가장 강하게 결합 */

/* 파싱의 시작점(Entry Point)과 반환 타입 정의 */
%start <Ast.program> program

%%

/* === 문법 규칙 === */

/* 프로그램 = 함수 리스트 + 파일 끝 */
program:
  | fun_list EOF { $1 }

/* 함수 리스트: 함수가 없거나, 함수가 계속 이어짐 */
fun_list:
  | /* 빈 상태 */ { [] }
  | fun_decl fun_list { $1 :: $2 }

/* 함수 선언: 이름(인자) { 변수선언; 본문 return 값; } */
fun_decl:
  | ID LPAREN param_list RPAREN LBRACE var_decl_opt stm RETURN exp SEMI RBRACE
    { { fname = $1; params = $3; locals = $6; body = $7; ret_expr = $9 } }

/* 매개변수 리스트 (쉼표로 구분) */
param_list:
  | /* 없음 */ { [] }
  | id_list { $1 }

/* ID 리스트 (param이나 var에서 사용) */
id_list:
  | ID { [$1] }
  | ID COMMA id_list { $1 :: $3 }

/* 지역 변수 선언 (옵션) */
var_decl_opt:
  | /* 없음 */ { [] }
  | VAR id_list SEMI { $2 } /* var x, y; */

/* === 문장 (Statement) === */
/* 주의: 문장의 연속(Seq) 처리 시 충돌을 막기 위해 오른쪽 재귀(Right Recursion) 사용 */

stm:
  | simple_stm { $1 }               /* 단일 문장 */
  | simple_stm stm { Seq($1, $2) }  /* 문장 뒤에 또 문장이 옴 */

simple_stm:
  | ID ASSIGN exp SEMI { Assign($1, $3) }                   /* x = E; */
  | TIMES exp ASSIGN exp SEMI { Store($2, $4) }             /* *p = E; */
  | ID DOT ID ASSIGN exp SEMI { FieldAssign($1, $3, $5) }   /* x.f = E; */
  
  /* 복잡한 할당: (*p).f = E; */
  | LPAREN TIMES exp RPAREN DOT ID ASSIGN exp SEMI { IndirectFieldAssign($3, $6, $8) }
  
  | OUTPUT exp SEMI { Output($2) }                          /* output E; */
  
  /* if 문 (else는 선택) */
  | IF LPAREN exp RPAREN LBRACE stm RBRACE { If($3, $6, None) }
  | IF LPAREN exp RPAREN LBRACE stm RBRACE ELSE LBRACE stm RBRACE { If($3, $6, Some($10)) }
  
  /* while 문 */
  | WHILE LPAREN exp RPAREN LBRACE stm RBRACE { While($3, $6) }

/* === 표현식 (Expression) === */
exp:
  | INT { Int($1) }
  | ID { Id($1) }
  | INPUT { Input }
  | NULL { Null }
  | LPAREN exp RPAREN { Paren($2) }  /* 괄호 */
  
  /* 이항 연산 */
  | exp PLUS exp { Add($1, $3) }
  | exp MINUS exp { Sub($1, $3) }
  | exp TIMES exp { Mul($1, $3) }
  | exp DIV exp { Div($1, $3) }
  | exp GT exp { Gt($1, $3) }
  | exp EQ exp { Eq($1, $3) }
  
  /* 함수 호출: E(arg1, arg2...) */
  | exp LPAREN args RPAREN { Call($1, $3) }
  
  /* 단항 연산 (우선순위 PREC_UNARY 적용) */
  | ALLOC exp %prec PREC_UNARY { Alloc($2) }    /* alloc E */
  | AMPERSAND ID %prec PREC_UNARY { VarRef($2) } /* &x */
  | TIMES exp %prec PREC_UNARY { Deref($2) }    /* *p */
  
  /* 레코드 */
  | LBRACE field_inits RBRACE { Record($2) }    /* {f:1, g:2} */
  | exp DOT ID { FieldAccess($1, $3) }          /* x.f */

/* 함수 호출 인자들 */
args:
  | /* 없음 */ { [] }
  | arg_list { $1 }

arg_list:
  | exp { [$1] }
  | exp COMMA arg_list { $1 :: $3 }

/* 레코드 초기화 필드들 */
field_inits:
  | /* 없음 */ { [] }
  | ID COLON exp { [($1, $3)] }
  | ID COLON exp COMMA field_inits { ($1, $3) :: $5 }