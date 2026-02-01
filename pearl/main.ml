(* test_all.ml *)
open Ast

(* 공통 파싱 및 분석 함수 *)
let run_test name source =
  Printf.printf "\n--------------------------------------------------\n";
  Printf.printf "[TEST] %s\n" name;
  Printf.printf "--------------------------------------------------\n";
  try
    let lexbuf = Lexing.from_string source in
    let prog = Parser.program Lexer.read lexbuf in
    Analyzer.analyze prog
  with
  | Lexer.Error msg -> Printf.printf "Lexer Error: %s\n" msg
  | Parser.Error -> Printf.printf "Parser Error: Syntax Error\n"
  | Analyzer.TypeError msg -> Printf.printf "Type Error: %s\n" msg
  | _ -> Printf.printf "Unknown Error\n"

(* 1. Store 함수 예제 (Polymorphic Function) *)
(* 인자 a의 타입이 무엇이든, b는 a를 가리키는 포인터여야 함 *)
let prog_store = {|
store(a, b) {
  *b = a;
  return 0;
}

main() {
  var x, y;
  x = 10;
  y = alloc 0;
  return store(x, y);
}
|}

(* 2. Foo 함수 예제 (Recursive Poly-variant Function) *)
(* 함수 포인터를 통한 자기 자신 호출 (무한 재귀 타입 추론) *)
let prog_foo = {|
foo(p,x) {
  var f,q;
  if (*p==0) { f=1; }
  else {
    q = alloc 0;
    *q = (*p)-1;
    f=(*p)*(x(q,x));
  }
  return f;
}

main() {
  var n;
  n = input;
  return foo(&n, foo);
}
|}

let () =
  print_endline "=== TIP Language Analysis Suite ===";
  
  (* 두 프로그램을 연속으로 테스트 *)
  run_test "Polymorphic Store" prog_store;
  run_test "Recursive Foo" prog_foo;
  
  print_endline "\n=== All Tests Finished ==="