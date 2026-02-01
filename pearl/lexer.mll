{
open Parser
exception Error of string
}

(* 정규 표현식 정의 *)
let white = [' ' '\t' '\n' '\r']+   (* 공백 문자들 *)
let digit = ['0'-'9']               (* 숫자 *)
let int = digit+                    (* 양수 정수 (음수는 파서에서 '-' 연산자로 처리) *)
let id = ['a'-'z' 'A'-'Z'] ['a'-'z' 'A'-'Z' '0'-'9' '_']* (* 식별자 (영문 시작) *)

rule read = parse
  | white { read lexbuf }           (* 공백은 무시하고 계속 읽음 *)
  | "//" [^ '\n']* { read lexbuf }  (* "//" 주석은 줄바꿈 전까지 무시 *)
  
  | int as i { INT (int_of_string i) } (* 정수 발견 시 INT 토큰 생성 *)
  
  (* 키워드 매칭 *)
  | "input" { INPUT }
  | "output" { OUTPUT }
  | "if" { IF }
  | "else" { ELSE }
  | "while" { WHILE }
  | "var" { VAR }
  | "return" { RETURN }
  | "alloc" { ALLOC }
  | "null" { NULL }
  
  (* 특수 기호 매칭 *)
  | "+" { PLUS }
  | "-" { MINUS }
  | "*" { TIMES }  (* 곱셈 또는 포인터 역참조 *)
  | "/" { DIV }
  | ">" { GT }
  | "==" { EQ }
  | "=" { ASSIGN }
  | "(" { LPAREN }
  | ")" { RPAREN }
  | "{" { LBRACE }
  | "}" { RBRACE }
  | ";" { SEMI }
  | "," { COMMA }
  | "." { DOT }
  | ":" { COLON }
  | "&" { AMPERSAND } (* 주소 연산자 *)
  
  | id as s { ID s } (* 키워드가 아닌 나머지 문자열은 변수명(ID) *)
  | eof { EOF }      (* 파일 끝 *)
  | _ { raise (Error ("Unexpected char: " ^ Lexing.lexeme lexbuf)) }