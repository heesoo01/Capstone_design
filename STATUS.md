# STATUS

Claude Code와 채팅이 같이 쓰는 진행 상황 파일이다. 맨 위가 최신이다. 항목 앞에 `[Code]` 또는 `[채팅]`을 붙인다.
이전 주제의 STATUS(2026-10-12까지)는 `archive_2026-11_이전주제/STATUS_old.md`에 있다.

## 지금 상태 요약 (2026-11-23)
- 주제: PMSM 액추에이터를 직접 구현해 Kinova Gen3 관절에 넣고, 이상 토크와 던지기 성능을 비교한다 (CLAUDE.md 1장).
- 팀 진행(민혁 저장소, 11/21 기준, 문서 확인): 단계 1 완료, 단계 2 틀 완료(동하가 다듬는 중), 단계 3 슬롯·페이로드·Jr 옵션 완료, 액추에이터 꽂기와 던지기는 아직.
- 이 PC에서 실행해 확인한 것: 없음.

## 열린 질문 (사용자 확인 필요)
- 희수의 담당 범위
- 과목 담당(심인욱)과 피드백 주신 분(유지원) 표기
- 현재 주차와 남은 발표 일정
- ~~`baseline_input_decel.mat`, Gen3 모델 실행 파일 공유 여부~~ → 둘 다 팀 저장소에 있음, 이 PC에서 실행 확인(2026-12-08)

## 작업 로그

### 2026-12-08 [Code] stage3 재현 1–4단계
- main `2972ca9`를 `work/stage3_repro_1208/`에 풀어 실행(팀 코드 수정 없음). 슬롯·공 반영·회전자 관성 시험 모두 PASS, 커밋값과 완전히 같음.
- 이상 토크 느린 동작(11-20 커밋 결과)만 4–5번째 자리에서 다름(최대 0.17 %). 11-21에 로그 방식이 1 ms 강제 → Refine 10으로 바뀐 뒤라서로 봄(옛 설정 재실행은 안 함). README 자릿수로는 같음.
- 5단계(액추에이터 꽂기): 희수가 MinGW-w64 애드온 설치(14.2.0) 후 실행, PASS, 실행 시간 열 빼고 커밋값과 완전히 같음(빌드 23 s + 실행 140 s). → **stage3 재현 끝.** 기록 `work/stage3_repro_1208/repro_log.md`. 다음: stage3 리뷰.

### 2026-12-08 [Code] stage2 팀 저장소 PR #8
- 팀 저장소 branch `heesoo/stage2-eval`(PR #7 branch 위에 쌓음) → PR #8 https://github.com/RAMS-Capstone/SME_Capstone/pull/8 (base `heesoo/stage1-review`). #7 병합 뒤 base를 main으로 바꿔야 함. 병합은 민혁.
- 내용: `stage2_actuator/eval_stage2.m`(work 스크립트를 팀 폴더 경로로 옮김), `results/stage2_eval_damping/throw.csv/.png`, README "재현과 평가" 절. 팀 폴더에서 build→eval 다시 실행, work 결과와 차이 0(실행 시간 열 제외). 출력 `work/stage2_eval_1208/team_run_stdout.txt`.
- 빌드된 `J2_Actuator*.slx`는 커밋 안 함(팀 clone에 untracked로 남음). 이 PC에 `gh` 없음 → PR은 브라우저로 열었음.
- RCV stage2 기록 올림(희수 "올려" 승인, entry `ent_alnrme8t25cp`, implement 단계).

### 2026-12-08 [Code] stage2 평가 S2-E1·S2-E3 (측정 기록)
- 희수 결정: 평가는 감쇠비 민감도와 던지기 토크 두 개만. 모델을 덜어내지 않고 그대로 두고, 강성 3단계·히스테리시스·J_WG 조사는 안 함. 18 V·10.4 A는 stage4에서.
- S2-E1(관절 고정 계단, ζ 0.02/0.05/0.1/0.2): 10 N·m 피크 19.39/18.58/17.44/15.71 N·m(손계산과 같음). **100 N·m 계단은 ζ와 상관없이 143–177 N·m로 감속기 순간 한계 125 N·m 초과.**
- S2-E3(1 ms 던지기 토크, 관절 움직임 강제): τ_J 피크 29.8 N·m(반복 한계 70의 43 %). FF 없으면 기록과 최대 2.53 N·m 차이(= Jr·q̈ 2.545), Jr FF 넣으면 0.33 N·m. ζ 0.02–0.2로 바꿔도 0.27–0.34 N·m로 영향 작음. iq 피크 7.12 A(효율 0.7 가정 E4의 10.04 A와 비율 0.709 → 무손실 모델 때문).
- 상세: `work/stage2_eval_1208/eval_log.md`. 팀 저장소 커밋 안 함, RCV 안 씀.

### 2026-12-08 [Code] stage2 리뷰
- `stage2_actuator/` 코드(빌드·시험대·시험·Python 기준)를 식과 대조. **버그 없음.** 에너지 일관성, 부호, 손계산(비틀림 0.714 mrad, iq −2.292 A, 91.17 N·m, 공진 37.7 Hz, 피크 18.54 N·m vs 시뮬 18.58)이 맞는다.
- 보완 후보 10개: 감쇠비 0.05가 피크를 정함, 강성 K2 고정(K1이면 31.9 Hz), J_WG 재확인(Jr의 32 %), 무손실 vs 효율 0.7, 히스테리시스 없음, 감속기 순간 피크, 과전류 감시 없음, 18 V·10.4 A 시험 없음, 넉넉한 허용오차, 커밋 CSV 형식.
- 평가 제안 S2-E1~E5(감쇠비, 강성, 던지기 토크 감속기 피크, 18 V·10.4 A, J_WG 조사).
- 문서: `docs/stage2_리뷰_1208.md`. 실행한 새 시뮬레이션은 없음(손계산만).

### 2026-12-08 [Code] stage2 재현 (희수 PC, R2026b) — PASS
- 희수 계획: 민혁이 해 둔 stage를 하나씩 재현 → 검토 → 평가 → 결정·PR → RCV(민혁 몫·희수 몫 구분)로 진행. stage2 시작.
- `work/stage2_repro_1208/`에 저장소 구조대로 복사해 `build_stage2_actuator` → `build_stage2_testbench` → `test_stage2_actuator` 실행(23초, 경고 없음). 12개 모두 Pass.
- 커밋된 `stage2_test_results.csv`는 5자리 반올림·`true` 형식이라 파일은 다르지만, 이번 값을 5자리로 반올림하면 12개 모두 같다(T1 피크 18.581 N·m, T4 22.303 mrad, T4b 0.08131 mrad 등).
- `verify_stage2.py`: 커밋된 기준 JSON과 최대 6.2e-12 차이(부동소수점).
- 상세: `work/stage2_repro_1208/repro_log.md`. 팀 저장소 커밋 안 함, RCV 안 씀. 다음: stage2 리뷰(식·블록 대조, 가정값).

### 2026-12-08 [Code] RCV stage1 기록 + stage2 할 일 후보 정리
- 희수 승인("올리고") 후 RCV 기록: `ent_50pqg8wv3l9m` "stage 1: 희수 PC 재현·평가·던지기 전류 구동(E4), 팀 저장소 PR #7" (implement, 2026-12-08).
- 팀 저장소 main 최신 확인(2972ca9, 변화 없음). stage2 문서·코드를 읽고 희수가 할 수 있는 일 8개를 `docs/stage2_할일_후보_1208.md`에 정리(실행은 안 함). 눈에 띈 점: stage2 모델은 무손실(효율·마찰 없음)인데 사양 계산은 η 0.7 가정.

### 2026-12-08 [Code] stage1 수정 + E4 (요청서 `prompts/stage1_수정_요청_1202.md`)
- 팀 저장소 갈래 `heesoo/stage1-review`에 5개 커밋, push 완료. PR #7 열림: https://github.com/RAMS-Capstone/SME_Capstone/pull/7 (main 대상, 병합은 민혁).
- Kt: `j2_params.m` 주석과 `docs/03` Kt 행에 대조 결과만 기록(값 그대로).
- 과전류 감시: `overcurrent_report.m` 추가, `test_stage1_pmsm`이 `stage1_overcurrent.csv`에 기록. 회귀: 시험 9개 CSV 바이트 동일, check_wiring WIRING MATCHES REFERENCE. T3만 초과(97.0 A, 7.82 ms).
- docs/03: 속도 여유 기준을 24 V 전압 한계 4098 rpm(여유 약 37 %)으로, 18 V 한 줄, 5절 6000 rpm에 설명 추가.
- 1 ms 기록: 원본 Gen3 모델을 출력 시각만 바꿔 재생성(`data/joint2_baseline_trace_1ms.csv`, 4,001표본). 피크·RMS·89표본 대비 차이가 `docs/01` 값과 같다. 실행에 Robot Library Data 지원 패키지가 필요했다(희수 설치).
- E4: iq 명령 피크 10.04 A(docs/03과 같음). 24 V·18 V 모두 |v| 피크 8.08 V(65 % / 86 %), 전압 제한·과전류 없음. 추종 오차는 효율 분기 경계의 명령 계단 2곳에서만 2.68 A, 그 외 0.077 A.
- 상세: `work/stage1_e4_1202/e4_log.md`. RCV 안 씀.

### 2026-12-02 [채팅] stage1 평가(V·E1·E2·E3) 결과 해석
- E3 원인 확인: 전류루프 폐루프 전달함수를 손으로 풀었다(PI 영점 −760 s⁻¹, 155 °C 모터 극과 어긋남 → 폐루프 극 −711, −6719 s⁻¹). 느린 극(시정수 1.41 ms)이 −7.2 % 꼬리를 남긴다. 계단 후 0.5/1/2/5 ms iq 계산값 9.1696/9.6328/9.8251/9.9793 A가 MATLAB 측정값과 4자리까지 같다. 적분 때문에 결국 10 A에 도달(정상상태 오차 없음).
- E1 해석: 속도상수 −4.2 %와 연속 토크 +3.85 %는 같은 원인(모델 Kt가 데이터시트 등가값보다 약 4 % 큼)을 두 방향에서 본 것. Kt 환산식 출처는 팀 `docs/03`에 있음(eval_log의 "출처 미확인"은 옛 메모 기준).
- E2 손계산 추가: 18 V·iq 20.9 A에서 전압이 허용하는 최고속도는 관절 기준 약 2.73 rad/s로, 던지기 요구 2.705 rad/s와 거의 같다(여유 약 1 %). A-18 사례에서 큰 전류와 최고속도가 겹치면 전압 제한에 걸릴 가능성이 높다(MATLAB 확인 아님).
- `docs/stage1_리뷰_1202.md`에 6절(평가 결과)을 추가했다.

### 2026-12-02 [Code] stage1 평가 V·E1·E2·E3 (측정 기록, PASS/FAIL 아님)
- 요청서 `prompts/stage1_평가_요청_1202.md`대로 `work/stage1_eval_1202/`에서 R2026b로 실행했다(32초, 경고 없음). 원본 `j2_params.m`은 안 고치고 모델 작업공간 `p`를 실행마다 덮어썼다. 기본값으로 돌린 T1·T2·T4가 재현 결과와 같아 방식이 기본 결과를 안 바꾼다는 것을 확인했다.
- **V**: vq 차이 2.81 V는 t = 0.15 s 한 점에서만 생긴다. 계단 앞뒤 ±1 ms를 빼면 3.7e-6 V. 1 ms 계단 근처는 5.2e-10 V로 0 s 근처 튐은 안 보였다. 채팅 쪽 추정(계단 순간 보간 차이)과 맞지만 보간이 원인이라는 직접 증명은 아니다.
- **E1**: 무부하 최고속도 Vmax 0.9배 429.10 rad/s(4097.6 rpm, 170.73 rpm/V, 데이터시트 4720 rpm 대비 −13.2 %), 1.0배 476.72 rad/s(4552.3 rpm, 189.68 rpm/V, −3.55 %, 198 rpm/V 대비 −4.20 %). Kt × IN = 0.4548 N·m, 438 mN·m 대비 +3.85 %.
- **E2 (18 V)**: T1 변화 없음. T2는 전압 한계에 0.339 ms 걸려 상승 0.350 → 0.465 ms, 최대 |v| 9.353 V(한계). T4 최고 속도 429.10 → 321.98 rad/s(3074.6 rpm). 오버슈트 0.
- **E3 (Rs 155 °C, 이득은 25 °C)**: 상승 0.350 → 0.427 ms, 계단 후 0.5/1/2 ms iq 9.57/9.98/10.00 → 9.17/9.63/9.83 A, 6 ms 안에 10 A 미도달(9.979 A). 원인 후보: PI 영점과 모터 극 상쇄가 깨져 느린 꼬리(미확인).
- 상세·표: `work/stage1_eval_1202/eval_log.md`, `eval_results.csv`, PNG 4장. 팀 저장소 커밋 안 함, RCV 안 씀.

### 2026-12-02 [채팅] stage1 재현 결과 해석
- `stage1_vs_simscape.png`를 직접 봤다. vq 두 선은 전 구간 겹치고, 0초와 0.15초(iq 명령 +10 → −10 A 계단) 순간에만 뾰족한 튐이 있다.
- vq 최대 차이 2.81 V의 원인 추정(미확인): 계단 순간 PI 비례항이 Kp×20 A ≈ 7.7 V 한꺼번에 뛰는데, 두 모델의 시간 간격이 달라 공통 시간축에 선형 보간할 때 생기는 차이로 보인다. 모델 차이라면 iq도 크게 달라야 하는데 iq 차이는 3.5e-4 A다. 확인 방법: 계단 시각 앞뒤 ±1 ms를 빼고 vq 최대 차이를 다시 계산.

### 2026-12-02 [Code] stage1 재현 (희수 PC, R2026b) — PASS
- 요청서 `prompts/stage1_재현_요청_1202.md`대로 진행했다. 팀 저장소를 2972ca9로 pull(작업 트리 깨끗했음), stage1 .m을 `work/stage1_repro_1202/`에 복사해 R2026b Update 1로 `run_stage1` 실행(60초, 경고 없음).
- 시험 9개: 커밋된 `stage1_test_results.csv`와 **9개 모두 차이 0**(저장된 15자리 기준), 전부 PASS.
- Simscape 비교: iq 최대 차이 3.4659e-4 A, ωm 3.2126e-5 rad/s → README 기준(3.5e-4, 3.2e-5)과 같음, PASS. vq 최대 차이 2.81 V는 판정에 안 쓰이고 기준값도 없어 비교하지 못했다(원인 미확인).
- Python 검증(Python 3.14, numpy 2.4.3): `verify_stage1.py` json이 커밋본과 1개 값만 6e-16 A 차이(부동소수점), `check_wiring.py` "WIRING MATCHES REFERENCE". 기본 python(msys64)에는 numpy가 없어 Python314 설치본을 썼다.
- 상세: `work/stage1_repro_1202/repro_log.md`. 팀 저장소에는 커밋하지 않았다. RCV에도 쓰지 않았다.

### 2026-12-02 [채팅] 스테이지1 리뷰(정리·평가 방법·수정 후보)
- 한 일: `stage1_motor/` 전체 파일(j2_params, build/test 스크립트, 검증 파이썬, 결과 CSV)과 팀 `docs/03`을 읽고 `docs/stage1_리뷰_1202.md`를 작성했다. 원격 최신(2972ca9)에서도 stage1은 11/18 이후 변경 없음을 확인했다.
- 결과: 식·결선 버그는 못 찾음. 보완 후보 8개(속도 여유 비교 기준, 데이터시트 대조·18 V·고온 저항 시험 추가, 과전류 감시, 1 ms 기록 미업로드, 디지털 지연, JWG 재확인). 수치 일부는 손계산이며 MATLAB 실행 결과가 아니다.
- 정정: 11/23 채팅에서 "관절 기준 6.28 rad/s 가능"이라 한 것은 틀림 → 24 V 전압 한계로 약 4.1~4.3 rad/s.
- `docs/team_notes/Kt_환산_설명_1124.md`의 "원출처 미확인"을 고침(`03` 문서에 maxon 자료 있음).
- 다음: 희수 PC에서 `run_stage1` 재현(E0) → E1~E3. 로컬 SME_Capstone_git은 원격보다 10커밋 뒤라 먼저 pull.

### 2026-11-24 [Code] RCV 연구노트 기록 "스테이지1: 모터 구현"
- 희수 승인("올려") 후 log_progress로 기록했다. 기록 id `ent_slrmecpqlhay`, 프로젝트 `prj_mso3xznduxw0`, stage implement, 날짜 2026-11-24. 본문은 희수가 준 그대로 올렸다.
- 첫 시도는 앱 자동 권한 검사에 막혔고, 직접 승인을 받은 뒤 성공했다.

### 2026-11-24 [Code] 모델링 포함범위 문서를 팀 저장소 갈래에 올림
- 팀 저장소 `SME_Capstone_git`에서 갈래 `heesoo/modeling-scope`를 만들고 `docs/모델링_포함범위_1124.md`를 `docs/04_관절2_모델링_포함범위.md`로 넣었다. `docs/README.md` 목록에 04를 추가했다(커밋 e1a1f3a, push 완료).
- 팀 저장소의 `stage1_motor/results/J2_PMSM_Stage1.slx`가 11/24 10:49에 MATLAB 저장으로 바뀌어 있었다. 희수 요청으로 원본으로 되돌렸다.
- PR #5 열림: https://github.com/RAMS-Capstone/SME_Capstone/pull/5 (main ← heesoo/modeling-scope, 자동 병합 가능). 민혁·동하가 영향도 추정을 확인한 뒤 합칠 예정. 합치는 건 민혁이 한다.

### 2026-11-23 [Code] MATLAB R2026b D 드라이브 재설치 확인
- 희수가 R2026b를 C에서 지우고 `D:\MATLAB\R2026b`(10.1 GB)에 다시 깔았다. R2026b Update 1, 툴박스 7개 같음. `Gen3_throw_baseline.slx` 열기와 `robotToTest`(바디 8개) 읽기 다시 확인.
- 설치 임시 폴더 `D:\_temp_matlab_R2026b_Windows`(0.6 GB)는 휴지통으로 보냈다. `C:\Program Files\MATLAB\R2026b` 잔여 폴더(0.69 GB, matlab.exe 없음)는 관리자 권한이 필요해 Claude가 못 지웠다(희수가 탐색기에서 삭제). PATH 순서는 R2026a → R2026b(D).

### 2026-11-23 [Code] MATLAB R2026b 설치 확인
- 희수가 R2026b를 설치했다. 확인 결과: `C:\Program Files\MATLAB\R2026b`(10.1 GB), 버전 26.2.0.3433840 (R2026b) Update 1, 툴박스 7개(MATLAB, Simulink, Simscape, Multibody, Electrical, Driveline, Robotics System Toolbox).
- `Gen3_throw_baseline.slx`(R2026b 저장)를 R2026b에서 열고 `robotToTest`(바디 8개)를 읽는 데 성공했다. R2026a에서는 같은 파일이 "최신 버전으로 생성됨" 오류로 안 열렸다.
- PATH의 `matlab`은 아직 R2026a를 가리킨다. 설치 임시 폴더 `D:\_temp_matlab_R2026b_Windows`(0.6 GB)가 남아 있다.
- 아직 안 한 것: 단계 1·2·3 스크립트 실행.

### 2026-11-23 [Code] 옛 사본 SME_Capstone/ 삭제(휴지통)
- 사용자 요청으로 git 연결 없는 옛 사본 `SME_Capstone/`을 휴지통에 보냈다. 이제 팀 저장소는 `SME_Capstone_git/`(git clone)만 쓴다.
- 지우기 전 비교: 텍스트 14개는 줄바꿈(CRLF)만 달랐고, PNG 11개는 바이트가 달랐지만 git 이력에 없는 재인코딩본이었다(stage2_tests.png를 눈으로 비교해 같은 그림 확인). 옛 사본에만 있는 파일은 없었다.
- CLAUDE.md의 경로를 `SME_Capstone_git/`으로 고쳤다.

### 2026-11-23 [Code] 민혁 저장소 팀 계정 이전 확인, 보드 연결, clone
- 민혁이 저장소를 `RAMS-Capstone/SME_Capstone`으로 옮긴 것을 확인했다(HEAD aadfae2 그대로). 희수가 민혁 역할을 Owner로 바꿨다.
- 저장소 Projects 탭에서 진행 보드(projects/1)를 연결했다. 보드 설명·README의 저장소 주소를 새 주소로 고쳤다.
- `SME_Capstone_git/`에 git clone 받음(원격 RAMS-Capstone/SME_Capstone). 옛 사본 `SME_Capstone/`은 그대로 두었다.
- 다음 할 일: 동하 초대 및 저장소 Write 권한, Draft 카드를 Issue로 바꿀지 결정.

### 2026-11-23 [Code] GitHub 팀 계정·진행 보드 만듦
- 한 일: GitHub Organization `RAMS-Capstone`을 만들고(희수 소유, 무료), 그 안에 Projects 보드 "PMSM 액추에이터 → Kinova Gen3 던지기"(https://github.com/orgs/RAMS-Capstone/projects/1, 비공개)를 만들었다.
- 카드 12개: 민혁 저장소(`chatelard25/SME_Capstone`, aadfae2) 문서 기준. Done 6(단계1, 단계3-1·3-2·3-3·3-3a·3-4), In Progress 1(단계2 동하), Todo 5(관절2 꽂기, 관절4→1, 단계4 던지기, 희수 PC 실행 확인, 희수 담당 정하기). 모두 Draft 카드이고 담당은 제목에 이름으로만 적었다.
- 못 한 것: 팀원 초대(GitHub ID 필요), 보드(칸반) 보기 추가, 민혁 저장소와 보드 연결(민혁 저장소를 팀 계정에 넣는 건 민혁이 결정).
- `heesoo01/Capstone_design` 저장소는 아직 희수 개인 계정에 있다.

### 2026-11-23 [Code] 이 폴더를 희수 GitHub 저장소에 올림
- 한 일: 현재 폴더 상태를 커밋(7b67912)하고 `https://github.com/heesoo01/Capstone_design` (Public, main)에 push했다.
- `.gitignore` 수정: archive로 옮긴 민혁 자료(`week*/이민혁/`), `RAM_upload_*`, `RCV_attach`, `matlab_results`가 다시 걸러지게 했고, `*.mp4`(중간발표 영상 53 MB)를 제외했다. `.mcp.json`과 `SME_Capstone/`은 원래대로 제외된다.
- 확인: 올린 파일과 과거 커밋 이력에서 토큰을 검사했고 발견되지 않았다. 공개 저장소에는 `feedback/` 교수님 피드백 원문이 포함된다.
- 다음 할 일: 팀원(민혁, 동하) Collaborator 초대. 팀 공식 저장소(`chatelard25/SME_Capstone`)와 역할을 어떻게 나눌지 팀과 정하기.

### 2026-11-23 [채팅] 주제 변경에 맞춰 폴더·지침 재구성
- 한 일:
  - 민혁 GitHub 저장소(aadfae2)를 `SME_Capstone/`으로 복사했다 (.git은 원격 도구로 쓸 수 없어 제외).
  - 동하용 안내 PDF 2개를 `docs/team_notes/`에 넣었다.
  - 이전 주제 자료(week5, week6, 중간발표, 제안발표 pptx, 간트, 옛 문서)를 `archive_2026-11_이전주제/`로 옮겼다. 삭제는 하지 않았다. 옛 CLAUDE.md, STATUS.md는 `CLAUDE_old.md`, `STATUS_old.md`로 보관했다.
  - CLAUDE.md를 새 주제로 다시 썼다. 민혁 작업 설명 `docs/민혁_작업_정리.md`를 작성했다.
  - `.gitignore`에 `SME_Capstone/`을 추가했다 (팀 저장소는 GitHub에서 관리).
- 결과: 위 파일들. 실행·수치 생성은 없다.
- 막힌 점: 이 PC 작업 환경에서는 GitHub에 접속할 수 없어 git clone을 못 했다.
- 다음: 희수 담당 정하기 → 단계 2 결과 이 PC에서 재현(`stage2_actuator`의 build/test 실행, MATLAB R2026a 호환 확인).
