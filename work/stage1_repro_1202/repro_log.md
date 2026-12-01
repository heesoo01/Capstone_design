# stage1 재현 기록 (2026-12-02, 희수 PC)

요청: `prompts/stage1_재현_요청_1202.md` (채팅 → Code). 목적은 민혁 PC 결과(2026-11-16, R2026b)가 희수 PC에서도 같은지 확인하는 것.

## 환경
- MATLAB 26.2.0.3433840 (R2026b) Update 1, `D:\MATLAB\R2026b\bin\matlab.exe`
- 팀 저장소 `SME_Capstone_git` main = `2972ca9` (pull 전 `aadfae2`, 10커밋 뒤였음). pull 전 작업 트리는 깨끗했다.
- `stage1_motor/` 마지막 변경 커밋: `9cea893` (Add stage 1 MATLAB run results)
- Python 검증: `C:\Users\cogml\AppData\Local\Programs\Python\Python314\python.exe` (3.14.2, numpy 2.4.3, matplotlib 3.11.2). PATH의 기본 python(msys64 3.12.12)에는 numpy·matplotlib가 없어서 이 설치본을 썼다. 새로 설치한 패키지는 없다.

## 실행 명령
1. `SME_Capstone_git/stage1_motor/*.m` 6개를 이 폴더에 복사
2. `"D:\MATLAB\R2026b\bin\matlab.exe" -batch "cd('D:/Capstone_design/work/stage1_repro_1202'); disp(version); run_stage1"` → 출력 `matlab_stdout.txt`, 약 60초, 종료 코드 0
3. `verification/`에 `verify_stage1.py`, `check_wiring.py`를 복사해서 실행 (팀 저장소의 커밋된 json·png를 덮어쓰지 않기 위해)
   - `python verify_stage1.py .` → `verification/verify_stdout.txt`, `stage1_verification.json/.png`, 종료 코드 0
   - `python check_wiring.py ../build_stage1_pmsm.m` → `verification/wiring_stdout.txt`, 종료 코드 0

경고 메시지: MATLAB 출력과 Python 출력 모두 경고나 오류 없음.

## 결과 1: 시험 9개 (`stage1_test_results.csv` vs 커밋된 `results/stage1_test_results.csv`)

| 시험 | 항목 | 커밋된 값 | 이번 값 | 차이 | 판정 |
|---|---|---|---|---|---|
| T1 | rise_10_90_ms | 0.34968931326284 | 0.34968931326284 | 0 | PASS |
| T1 | vmag_max_V | 3.86415888150136 | 3.86415888150136 | 0 | PASS |
| T2 | rise_10_90_ms | 0.349690262420793 | 0.349690262420793 | 0 | PASS |
| T2 | vmag_max_V | 11.7306369541746 | 11.7306369541746 | 0 | PASS |
| T3 | iq_min_A | -97.0043398446541 | -97.0043398446541 | 0 | PASS |
| T3 | recover_to_9p8A_ms | 2.37666697241428 | 2.37666697241428 | 0 | PASS |
| T4 | wm_at_20ms | 109.729370172218 | 109.729370172218 | 0 | PASS |
| T4 | wm_peak | 429.099643537283 | 429.099643537283 | 0 | PASS |
| T5 | iq_final_A | 20.8999998644105 | 20.8999998644105 | 0 | PASS |

CSV에 저장된 15자리까지 9개 모두 같다.

## 결과 2: 직접 구현 모터 vs Simscape PMSM (`stage1_vs_simscape.csv`)

| 항목 | 이번 값 | README 기준 | 스크립트 통과 기준 |
|---|---|---|---|
| iq 최대 차이 | 3.4659e-4 A | 3.5e-4 A | < 0.2 A |
| id 최대 차이 | 1.1914e-5 A | (README에 없음) | < 0.2 A |
| ωm 최대 차이 | 3.2126e-5 rad/s | 3.2e-5 rad/s | < 1% × 피크 |
| ωm 피크 (dq / Simscape) | 429.0996 / 429.0996 rad/s | 429.1 | — |
| vq 최대 차이 | 2.8103 V | (README에 없음) | 판정에 안 씀 |

스크립트 판정: PASS. README에 적힌 두 값(반올림)과 같다.
- 커밋된 저장소에는 `stage1_vs_simscape.csv`가 없고 png만 있어서, 소수점 전체 자리 비교는 README의 반올림 값으로만 했다.
- vq 최대 차이 2.81 V는 통과 판정에 쓰이지 않고 README에도 없어서 민혁 결과와 비교할 기준이 없다. 원인은 확인하지 않았다. 후보: 0.15 s에 iq 명령이 +10 → −10 A로 바뀔 때 두 모델의 PI 출력이 순간적으로 다른 것. `stage1_vs_simscape.png` 세 번째 그래프로 확인해야 한다.

## 결과 3: Python 검증
- `verify_stage1.py`: 새 `stage1_verification.json`을 커밋본과 키별로 비교하니 1개 값만 다르다. `T4_free_rotor/max_abs_diff_id_A` 3.057943202e-8 vs 3.057943262e-8 (차이 약 6e-16 A). 부동소수점 끝자리 차이이고, 원인 후보는 numpy 버전 차이다(민혁 쪽 버전은 모름).
- `check_wiring.py`: "WIRING MATCHES REFERENCE". 출력이 커밋된 `wiring_check.log`와 같다(파일 앞 BOM 1글자만 다름).

## 결론
희수 PC(R2026b Update 1)에서 stage1이 민혁 결과와 같게 재현된다. 시험 9개 차이 0, Simscape 비교 PASS(README 수치와 같음), Python 검증 PASS.

## 이 폴더의 파일
- 복사한 스크립트: `*.m`, `verification/*.py`
- MATLAB 결과: `stage1_test_results.csv`, `stage1_tests.png`, `stage1_vs_simscape.csv/.png`, `J2_PMSM_Stage1.slx`, `J2_PMSM_SimscapeRef.slx`, `matlab_stdout.txt`
- Python 결과: `verification/stage1_verification.json/.png`, `verification/verify_stdout.txt`, `verification/wiring_stdout.txt`
- MATLAB 캐시(`slprj/`, `*.slxc`)는 git에서 제외
