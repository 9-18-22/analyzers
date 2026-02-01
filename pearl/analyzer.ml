(* analyzer.ml *)
open Ast

exception TypeError of string

(* === 1. 타입 정의 (Type Definitions) === *)
type typ =
  | TInt                    (* int *)
  | TFun of typ list * typ  (* (T1, ..., Tn) -> T *)
  | TPtr of typ             (* &T (Pointer) *)
  | TVar of tv ref          (* Type Variable *)

and tv =
  | Unbound of int          (* 루트 노드 *)
  | Link of typ             (* 링크 노드 *)

(* 새로운 타입 변수 생성 *)
let gensym_counter = ref 0
let fresh_tvar () =
  let id = !gensym_counter in
  incr gensym_counter;
  TVar (ref (Unbound id))

(* === 2. Union-Find 알고리즘 === *)

(* [FIND] 경로 압축 포함 *)
let rec find t =
  match t with
  | TVar ({ contents = Link parent } as r) ->
      let root = find parent in
      r := Link root;
      root
  | _ -> t

(* [UNIFY] 단일화 연산 *)
let rec unify t1 t2 =
  let t1 = find t1 in
  let t2 = find t2 in

  if t1 == t2 then () (* 물리적으로 같은 객체면 통과 *)
  else match (t1, t2) with
  | (TVar r1, TVar r2) -> r1 := Link t2
  | (TVar r, t) | (t, TVar r) -> r := Link t
  | (TInt, TInt) -> ()
  | (TPtr a, TPtr b) -> unify a b
  | (TFun (args1, ret1), TFun (args2, ret2)) ->
      if List.length args1 <> List.length args2 then
        raise (TypeError "Function argument count mismatch");
      List.iter2 unify args1 args2;
      unify ret1 ret2
  | _ -> raise (TypeError "Type Mismatch: Unification failed")


(* === 3. 출력 함수 (핵심 수정: Mu 타입 지원) === *)
(* 재귀 구조를 탐지하여 μt. (...) 형태로 변환하는 로직 *)
let string_of_type t =
  (* 이름 생성기 (t, t1, t2 ...) *)
  let next_name_idx = ref 0 in
  let get_next_name () =
    let i = !next_name_idx in
    incr next_name_idx;
    if i = 0 then "t" else "t" ^ string_of_int i
  in

  (* loop: 현재 타입 t와 방문 기록(visited)을 받아 문자열 반환 *)
  (* visited: (typ * (string * bool ref)) list 
     -> (타입객체, (할당된이름, 재귀사용여부)) *)
  let rec loop t visited =
    let t = find t in (* 항상 대표 원소로 작업 *)
    
    (* 1. 사이클 체크: 이미 방문 중인 노드인지 확인 *)
    try
      let (name, used_ref) = List.assq t visited in
      used_ref := true; (* "이 타입은 재귀적으로 참조되었습니다" 표시 *)
      name (* 이름(t)만 반환하고 종료 *)
    with Not_found ->
      (* 2. 첫 방문: 임시 이름 할당하고 방문 목록에 추가 *)
      let name = get_next_name () in
      let used_ref = ref false in
      let new_visited = (t, (name, used_ref)) :: visited in
      
      let body = match t with
        | TInt -> "int"
        | TPtr t' -> "↑" ^ loop t' new_visited (* 이미지의 ↑ 기호 사용 *)
        | TFun (args, ret) ->
            let args_s = List.map (fun a -> loop a new_visited) args in
            "(" ^ String.concat ", " args_s ^ ") -> " ^ loop ret new_visited
        | TVar _ -> "?t" (* Unbound 상태 *)
      in
      
      (* 3. 결과 조합: 만약 재귀적으로 참조되었다면(used_ref가 true) μt. 붙이기 *)
      if !used_ref then "μ" ^ name ^ ". " ^ body
      else body

  in
  loop t []

(* === 4. 분석 로직 (Constraints Extraction) === *)
module Env = Map.Make(String)

let rec analyze_exp env e =
  match e with
  | Int _ | Input -> TInt
  | Id id -> 
      (try Env.find id env 
       with Not_found -> raise (TypeError ("Unbound variable: " ^ id)))
  | Add(e1, e2) | Sub(e1, e2) | Mul(e1, e2) | Div(e1, e2) ->
      unify (analyze_exp env e1) TInt; unify (analyze_exp env e2) TInt; TInt
  | Eq(e1, e2) | Gt(e1, e2) ->
      unify (analyze_exp env e1) TInt; unify (analyze_exp env e2) TInt; TInt
  | Alloc e -> TPtr (analyze_exp env e)
  | VarRef id -> TPtr (analyze_exp env (Id id))
  | Deref e -> 
      let alpha = fresh_tvar () in
      unify (analyze_exp env e) (TPtr alpha); alpha
  | Null -> TPtr (fresh_tvar ())
  | Call (func, args) ->
      let ret_type = fresh_tvar () in
      let arg_types = List.map (analyze_exp env) args in
      unify (analyze_exp env func) (TFun (arg_types, ret_type));
      ret_type
  | Paren e -> analyze_exp env e
  | _ -> failwith "Record types not implemented"

let rec analyze_stmt env s ret_type =
  match s with
  | Assign (id, e) -> unify (analyze_exp env (Id id)) (analyze_exp env e)
  | Store (e1, e2) -> unify (analyze_exp env e1) (TPtr (analyze_exp env e2))
  | Output e -> unify (analyze_exp env e) TInt
  | Seq (s1, s2) -> analyze_stmt env s1 ret_type; analyze_stmt env s2 ret_type
  | If (c, s1, s2) ->
      unify (analyze_exp env c) TInt;
      analyze_stmt env s1 ret_type;
      (match s2 with Some s -> analyze_stmt env s ret_type | None -> ())
  | While (c, s) -> unify (analyze_exp env c) TInt; analyze_stmt env s ret_type
  | _ -> ()

let analyze prog =
  Printf.printf "=== Type Analysis Start ===\n";
  try
    let global_env = List.fold_left (fun env fn -> 
      Env.add fn.fname (fresh_tvar ()) env
    ) Env.empty prog in

    List.iter (fun fn ->
      let params = List.map (fun _ -> fresh_tvar ()) fn.params in
      let ret = fresh_tvar () in
      unify (Env.find fn.fname global_env) (TFun (params, ret));
      let env = List.fold_left2 (fun e p t -> Env.add p t e) global_env fn.params params in
      let env = List.fold_left (fun e l -> Env.add l (fresh_tvar ()) e) env fn.locals in
      analyze_stmt env fn.body ret;
      unify ret (analyze_exp env fn.ret_expr)
    ) prog;

    Printf.printf "Result: OK (Constraints Solved)\n";
    Printf.printf "--- Inferred Types ---\n";
    List.iter (fun fn ->
      (* 수정된 string_of_type 사용 *)
      Printf.printf "%s: %s\n" fn.fname (string_of_type (Env.find fn.fname global_env))
    ) prog

  with TypeError msg ->
    Printf.printf "Result: Error\n";
    Printf.printf "[Type Error] %s\n" msg