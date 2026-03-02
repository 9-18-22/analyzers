# --- solver.py ---
# [타입 판사] 흩어진 타입 정보들을 모아 최종적인 '판결'을 내리는 엔진
# 1. "Union-Find(서로소 집합)" 알고리즘을 사용해 "타입이 같아야 하는 그룹"을 관리
# 2. 여러 변수나 노드가 하나의 그룹으로 묶이면, 그 그룹은 단 하나의 '최종 타입' 가짐
# 3. 예: (a = b), (b = 10) 이라면 {a, b, 10}은 모두 'int' 그룹

class TypeSolver:
    def __init__(self):
        # [parent] 각 원소(변수/노드)가 속한 그룹의 "대표(Root)"를 가리킴
        # 초기 상태: 모든 원소는 자기 자신을 대표로 가리키는 독립된 상태
        self.parent = {}
        
        # [type_info] 각 그룹의 '대표'에게 부여된 실제 타입 정보(int, float 등)
        # 그룹 전체의 타입 정보는 오직 '대표'의 이름표에만 기록
        self.type_info = {}

    def find(self, i):
        """
        원소 i가 속한 그룹의 [최종 대표]를 찾아 반환
        '경로 압축(Path Compression)'을 통해 탐색 속도를 최적화
        """
        if i not in self.parent:
            self.parent[i] = i
            return i
        
        # 자기 자신을 가리키면 대표
        if self.parent[i] == i:
            return i
            
        # 재귀적으로 올라가며 대표를 찾고, 찾은 대표를 부모로 직접 연결(최적화)
        self.parent[i] = self.find(self.parent[i])
        return self.parent[i]

    def union(self, i, j):
        """
        두 개의 독립된 그룹을 하나로 합침 (Merge)
        i 그룹의 대표를 j 그룹의 대표 아래로 소속시킴
        """
        root_i = self.find(i)
        root_j = self.find(j)
        
        if root_i != root_j:
            self.parent[root_i] = root_j
            return True # 합치기 성공
        return False # 이미 같은 그룹

    def unify(self, t1, t2):
        """
        [핵심 로직] "t1과 t2의 타입은 반드시 같아야 한다"는 제약을 해결 (Unification)
        단순히 그룹을 합칠 뿐만 아니라, 호환되지 않는 타입이 섞이는지 감시
        """
        # 1. 각 원소의 대표(Root)를 찾습니다.
        r1 = self.find(t1)
        r2 = self.find(t2)
        
        # 이미 같은 그룹(이미 같은 타입으로 결정됨)이라면 종료
        if r1 == r2:
            return

        # 2. 각 그룹이 가지고 있는 기존 타입 정보를 가져옵니다.
        type1 = self.type_info.get(r1)
        type2 = self.type_info.get(r2)

        # 3. 두 그룹을 하나로 통합합니다. (r1을 r2 그룹에 귀속)
        self.union(r1, r2)
        new_root = self.find(r2) # 통합된 그룹의 새로운 대표

        # ---------------------------------------------------------
        # 4. [타입 추론 규칙] 두 그룹의 타입을 하나로 결정하는 과정
        # ---------------------------------------------------------
        final_type = None
        
        if type1 and type2:
            # 사례 A: 두 그룹의 타입이 동일할 경우
            if type1 == type2:
                final_type = type1
            
            # 사례 B: 타입 승격 (Type Promotion) - int와 float가 만나면 float이 이김
            elif {type1, type2} == {'int', 'float'}:
                final_type = 'float'
            
            # 사례 C: 타입 충돌 (Type Mismatch) - 호환 불가능한 타입
            else:
                raise TypeError(f" [타입 에러] {type1}과 {type2}는 호환될 수 없습니다.")
        
        else:
            # 사례 D: 한 쪽만 정보가 있거나 둘 다 없을 경우, 정보가 있는 쪽을 따름
            final_type = type1 or type2

        # 5. 결정된 '최종 타입'을 새로운 대표의 이름표에 기록
        if final_type:
            self.type_info[new_root] = final_type