# --- analyzer.py ---
# [코드 탐정] AST를 수색하여 변수와 연산의 '타입 퍼즐'을 맞추는 핵심 로직
# 1. main.py로부터 전달받은 코드 구조(AST)를 재귀적으로 탐색
# 2. 각 노드가 어떤 타입이어야 하는지 '제약 조건'을 찾음
# 3. Solver(Union-Find)와 "A의 타입은 B와 같아야 한다"는 단일화(Unification)를 수행

def analyze_ast(node, solver):
    """
    AST 노드를 재귀적으로 순회(Visitor Pattern)하며 타입 규칙을 생성
    Args:
        node (Lark.Tree/Token): 현재 분석 중인 AST의 마디 또는 끝단
        solver (TypeSolver): 타입 추론 및 단일화(Unification)를 수행하는 엔진

    Returns:
        node/str: 분석을 마친 노드 객체 또는 변수명(문자열)
    """

    # ---------------------------------------------------------
    # [기저 사례] 더 이상 쪼갤 수 없는 리프 노드(Leaf Node) 처리
    # ---------------------------------------------------------
    if isinstance(node, str) or not hasattr(node, 'data'):
        return str(node)

    # ---------------------------------------------------------
    # 1. 리터럴 노드 (Literal Nodes): 명시적인 타입을 확정하는 단계
    # ---------------------------------------------------------
    if node.data == 'number':
        solver.type_info[solver.find(node)] = 'int' # "이 노드는 정수(int) 타입이다"라고 타입을 확정하여 기록
        return node

    elif node.data == 'float_num':
        solver.type_info[solver.find(node)] = 'float'
        return node
    
    elif node.data == 'string_lit':
        solver.type_info[solver.find(node)] = 'string'
        return node

    # [변수 참조] 변수 이름을 추출하여 반환 (예: x = y 에서 'y')
    elif node.data == 'var':
        return str(node.children[0]) 

    # ---------------------------------------------------------
    # 2. 연산 노드 (Operation Nodes): 타입 간의 '단일화(Unification)' 단계
    # ---------------------------------------------------------
    
    # [중간 규칙] 단순 연결 통로(exp, term 등)는 자식 노드 분석을 그대로 이어감
    elif node.data in ('comparison', 'exp', 'term', 'factor'):
        return analyze_ast(node.children[0], solver)
    
    # [산술 연산] +, -, *, /
    elif node.data in ('add', 'sub', 'mul', 'div'):
        left = analyze_ast(node.children[0], solver)
        right = analyze_ast(node.children[1], solver)
        
        # [제약 조건 1] "좌항과 우항의 타입은 동일해야 한다" (Unify)
        solver.unify(left, right)
        # [제약 조건 2] "연산 전체 결과의 타입은 좌항의 타입과 동일해야 한다"
        solver.unify(node, left)
        return node
    
    # [비교 연산] ==, !=, <, >
    elif node.data in ('eq', 'neq', 'lt', 'gt'):
        left = analyze_ast(node.children[0], solver)
        right = analyze_ast(node.children[1], solver)
        
        # [제약 조건] "비교하는 두 대상의 타입은 서로 일치해야 한다"
        solver.unify(left, right)
        # [타입 확정] "비교 연산의 결과는 연산자와 상관없이 무조건 bool 타입이다"
        solver.type_info[solver.find(node)] = 'bool'
        return node

    # ---------------------------------------------------------
    # 3. 할당 및 함수 (Control/Assignment): 흐름을 정의하는 단계
    # ---------------------------------------------------------
    
    # [할당문] 변수 = 값;
    elif node.data == 'assign':
        var_name = str(node.children[0])
        rhs_type_key = analyze_ast(node.children[1], solver)
        
        # [제약 조건] "변수의 타입은 우항(RHS)의 타입과 일치하도록 강제한다"
        solver.unify(var_name, rhs_type_key)
        return None 
    
    # [표준 입력] input()
    elif node.data == 'input_exp':
        # "사용자 입력 함수 호출 결과는 항상 string 타입이다"
        solver.type_info[solver.find(node)] = 'string'
        return node
    
    # [최상위 프로그램] 문장들의 집합
    elif node.data == 'program':
        for child in node.children:
            analyze_ast(child, solver)