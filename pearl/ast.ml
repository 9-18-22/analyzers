(* ast.ml *)

(* 식별자(변수명, 함수명 등)는 문자열로 관리 *)
type id = string

(* 표현식 (Expression): 결과값이 있는 계산식 *)
type exp = 
  | Int of int                (* 정수: 42, 0, -1 *)
  | Id of id                  (* 변수: x, y *)
  | Add of exp * exp          (* 덧셈: E + E *)
  | Sub of exp * exp          (* 뺄셈: E - E *)
  | Mul of exp * exp          (* 곱셈: E * E *)
  | Div of exp * exp          (* 나눗셈: E / E *)
  | Gt of exp * exp           (* 비교: E > E (결과는 0 또는 1) *)
  | Eq of exp * exp           (* 동등 비교: E == E *)
  | Input                     (* 입력: input 키워드 *)
  | Call of exp * exp list    (* 함수 호출: func(arg1, arg2) *)
  | Alloc of exp              (* 메모리 할당: alloc E *)
  | VarRef of id              (* 주소 참조: &x *)
  | Deref of exp              (* 포인터 역참조: *p *)
  | Null                      (* 널 포인터: null *)
  | Record of (id * exp) list (* 레코드 생성: {f:1, g:2} *)
  | FieldAccess of exp * id   (* 필드 접근: x.f *)
  | Paren of exp              (* 괄호: (E) - 구조 유지용 *)

(* 문장 (Statement): 상태를 바꾸거나 명령을 수행하는 단위 *)
type stm = 
  | Assign of id * exp                 (* 변수 할당: x = 3; *)
  | Store of exp * exp                 (* 포인터 저장: *p = 3; *)
  | FieldAssign of id * id * exp       (* 필드 갱신: x.f = 3; *)
  | IndirectFieldAssign of exp * id * exp (* 포인터 필드 갱신: ( *p).f = 3; *)
  | Output of exp                      (* 출력: output x; *)
  | Seq of stm * stm                   (* 문장 연결: S1 S2 *)
  | If of exp * stm * stm option       (* 조건문: if (E) S [else S] *)
  | While of exp * stm                 (* 반복문: while (E) S *)
  | Noop                               (* 빈 문장 (구현 편의상 사용) *)

(* 함수 선언 구조체 *)
type fun_decl = {
  fname : id;           (* 함수 이름 *)
  params : id list;     (* 매개변수 리스트 *)
  locals : id list;     (* 지역변수 리스트 (var x, y;) *)
  body : stm;           (* 함수 본문 *)
  ret_expr : exp;       (* 반환값 (return E;) *)
}

(* 프로그램 전체는 함수들의 리스트입니다 *)
type program = fun_decl list