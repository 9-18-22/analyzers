# --- main.py ---
# [중앙 지휘소] 모든 부품을 연결하여 타입 분석 시나리오를 실행하는 파일
# 1. Grammar: 언어의 규칙을 정의합니다.
# 2. Parser: 규칙에 따라 코드를 해석하여 트리(AST)를 만듬
# 3. Analyzer: 트리 속에서 타입 단서(제약 조건)를 수집
# 4. Solver: 수집된 단서로 최종 타입을 판결

from lark import Lark
from grammar import tip_grammar
from analyzer import analyze_ast
from solver import TypeSolver

def run_analysis(code):
    """
    소스코드를 입력받아 [파싱 -> 분석 -> 해결 -> 출력]의 전 과정을 지휘합니다.
    """
    
    # ---------------------------------------------------------
    # 1. 파서(Parser) 준비: 설계도(Grammar)를 읽어 분석기 구축
    # ---------------------------------------------------------
    # 'program' 규칙을 시작점으로 삼아 Lark 파서를 초기화
    parser = Lark(tip_grammar, start='program')

    try:
        # ---------------------------------------------------------
        # 2. 구문 분석(Parsing): 텍스트 코드를 '트리 구조(AST)'로 변환
        # ---------------------------------------------------------
        # 컴퓨터가 이해하기 쉬운 계층 구조인 추상 구문 트리(AST)를 생성
        tree = parser.parse(code)
        
        print("[1단계] 추상 구문 트리(AST) 생성 완료")
        print("-" * 30)
        print(tree.pretty()) # 트리의 형태를 시각적으로 출력
        print("-" * 30)

        # ---------------------------------------------------------
        # 3. 분석 및 해결(Analysis & Solve): 탐정과 판사의 협업
        # ---------------------------------------------------------
        # [판사] 타입 정보를 관리할 Solver 객체를 생성
        solver = TypeSolver()
        
        # [탐정] 생성된 트리를 순회하며 solver에게 타입 제약 조건을 보고
        analyze_ast(tree, solver)

        # ---------------------------------------------------------
        # 4. 결과 리포트: 변수별 최종 타입 판결문 출력
        # ---------------------------------------------------------
        print("\n✅ [2단계] 타입 추론 결과 리포트")
        print("=" * 40)
        
        # solver에 등록된 변수(문자열 ID)들만 골라내어 가나다순으로 정렬
        variables = sorted([v for v in solver.parent.keys() if isinstance(v, str)])
        
        for var in variables:
            # 변수가 속한 그룹의 '대표'를 찾아 최종 확정된 타입을 가져옴
            root = solver.find(var)
            final_type = solver.type_info.get(root, "Unknown (추론 불가)")
            
            print(f"변수명: {var:<12} | 최종 타입: {final_type}")
        print("=" * 40)

    except Exception as e:
        # 문법 오류나 타입 충돌 발생 시 에러 메시지를 출력
        print(f"[분석 중단] 오류 발생: {e}")


# ---------------------------------------------------------
# [테스트 실행] 실제 분석할 코드를 넣고 가동
# ---------------------------------------------------------
if __name__ == "__main__":
    # 시나리오: 정수, 실수, 문자열 변수가 서로 연산되는 과정 분석
    test_code = """
        age = 25;
        height = 175.5;
        name = "Gemini";
        
        # 타입 승격 테스트 (int + int = int)
        next_age = age + 1;
        
        # 타입 승격 테스트 (int + float = float)
        score = age + height;
    """
    
    print("TIP 언어 타입 분석기를 시작합니다...\n")
    run_analysis(test_code)