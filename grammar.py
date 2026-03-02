# Lark 라이브러리를 위한 TIP(Tiny Imperative Language) 문법 정의
# 우리가 분석하고자 하는 간단한 프로그래밍 언어의 규칙을 정의
# -------------------------------------------------------------
# 목적: 문법 기반으로 Lark가 소스코드를 분석하여 구조적인 데이터(AST)로 변환(컴퓨터가 이해하기 쉬운 구조적인 데이터)
# 계층 구조: Program -> Statement -> Assignment -> Comparison -> Exp -> Term -> Factor
# -------------------------------------------------------------

tip_grammar = """
    // [시작점] 모든 프로그램은 여기서부터 분석을 시작
    ?start: program

    // [구조] 문장(statement)의 연속으로 구성
    program: statement*

    // [문장] 현재는 할당문(assign)만 지원하며, 추후 제어문(if, while) 확장
    ?statement: assign

    // [할당문] 예: x = 5 + 3;
    // ID(변수명)와 세미콜론(;) 사이의 comparison 결과를 저장
    assign: ID "=" comparison ";"
    
   // [비교 연산] ==, !=, <, > 등의 관계 연산자 (우선순위 가장 낮음)
    // -> eq, neq 등은 AST에서 노드 이름으로 식별하기 위한 별칭
    ?comparison: exp
        | comparison "==" exp -> eq
        | comparison "!=" exp -> neq
        | comparison "<" exp -> lt
        | comparison ">" exp -> gt

    // [산술 연산: 덧셈/뺄셈]
    ?exp: term
        | exp "+" term -> add
        | exp "-" term -> sub

    // term(항) 규칙(곱셈과 나눗셈)
    // exp와 term으로 분리하는 것은 연산자 우선순위(곱셈/나눗셈 먼저)를 위함
    ?term: factor
        | term "*" factor -> mul
        | term "/" factor -> div
    
    // factor(인자)는 가장 기본적인 값의 단위를 정의
    ?factor: FLOAT        -> float_num   // 실수
           | NUMBER       -> number      // 정수
           | ESCAPED_STRING -> string_lit// 문자열
           | ID           -> var         // 변수 참조 (예: a, b)
           | "input" "(" ")" -> input_exp // input() 함수 호출
           | "(" comparison ")"          // 괄호로 묶인 표현식

    // --- 터미널(Terminal) 정의 ---
    // 터미널은 문법의 가장 마지막 단위로, 실제 코드 조각과 대응
    // Lark의 공용 터미널 라이브러리(common)에서 미리 정의된 것들을 가져옴
    %import common.CNAME -> ID          // C언어 스타일 변수 이름(알파벳, 숫자, 밑줄)을 ID로 지정
    %import common.ESCAPED_STRING       // 따옴표로 묶인 문자열
    %import common.WS                   // 공백 (스페이스, 탭, 줄바꿈)
    %ignore WS                          // 공백은 분석 시 무시

    // FLOAT와 NUMBER 터미널을 직접 정의
    // Lark는 먼저 정의된 터미널에 높은 우선순위를 부여하기 때문에,
    // NUMBER보다 FLOAT를 먼저 정의해야 실수를 정확히 인식할 수 있음
    FLOAT: /(\d)+\.(\d)*/
    NUMBER: /(\d)+/
"""
