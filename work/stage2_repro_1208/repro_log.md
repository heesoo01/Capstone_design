# stage2 재현 기록 (2026-12-08, 희수 PC)

목적: 민혁 PC(2026-11-21, R2026b) stage2 결과(`J2_Actuator` 1자유도 시험 12개 항목)가 희수 PC에서도 같은지 확인. stage2 검토·평가의 출발점.

## 환경
- MATLAB 26.2.0.3433840 (R2026b) Update 1, `D:\MATLAB\R2026b\bin\matlab.exe`
- 팀 저장소 main `2972ca9` (stage2 마지막 변경 `2765d3b`, 2026-11-21). 작업 트리 깨끗.
- Python 3.14.2 (`C:\Users\cogml\AppData\Local\Programs\Python\Python314\python.exe`), numpy 2.4.3, matplotlib 3.11.2

## 실행
팀 저장소 결과를 덮어쓰지 않도록 저장소와 같은 폴더 구조로 복사했다.
```
work/stage2_repro_1208/
  stage1_motor/j2_params.m                 (main 그대로)
  stage1_motor/results/J2_PMSM_Stage1.slx  (main에 커밋된 민혁 빌드 그대로, 다시 빌드하지 않음)
  stage2_actuator/*.m, verify_stage2.py, stage2_reference.json
```
1. `"D:\MATLAB\R2026b\bin\matlab.exe" -batch "cd('.../stage2_actuator'); disp(version); build_stage2_actuator; build_stage2_testbench; test_stage2_actuator"` → `matlab_stdout.txt`, 23초, 종료 코드 0, 경고 없음
2. `python stage2_actuator/verify_stage2.py py_out` → `py_out/stage2_reference.json/.png`, 종료 코드 0

## 결과 1: MATLAB 시험 12개
스크립트 판정: 12개 모두 Pass, "PASS: J2_Actuator meets all four bench tests."

커밋된 `results/stage2_test_results.csv`는 숫자가 유효숫자 5자리로 반올림돼 있고 Pass 열이 `true`로 적혀 있다. 이번 실행의 `writetable` 출력은 15자리와 `1`이다. 그래서 파일 전체 비교(`cmp`)는 다르고, **이번 값을 5자리로 반올림하면 12개 모두 커밋값과 같다.**

| 시험 | 항목 | 이번 값 | 커밋값(5자리) | Python 기준 |
|---|---|---|---|---|
| T1 | τ_J 끝값 | 9.99991566 N·m | 9.9999 | 9.99993849 |
| T1 | 비틀림 끝값 | 7.142888e-4 rad | 0.00071429 | 7.142857e-4 |
| T1 | τ_J 순간 피크 | 18.5814123 N·m | 18.581 | 18.5814553 |
| T1 | iq 끝값 | −2.29242784 A | −2.2924 | −2.29242784 |
| T2 | τ_J 차이(T1 대비) | 0 | 0 | 0 |
| T2 | iq 끝값(부호 반대) | 2.29242784 A | 2.2924 | 2.29242784 |
| T3 | iq 명령 최대 | 20.9 A | 20.9 | 20.9 |
| T3 | τ_J 끝값 | 91.1689338 N·m | 91.169 | 91.1697181 |
| T4 | 진자 각도 차이 최대 | 22.3029155 mrad | 22.303 | 22.3029330 |
| T4 | iq 피크 | 2.46673061 A | 2.4667 | 2.46673061 |
| T4b | Jr 보상 후 각도 차이 | 0.0813103520 mrad | 0.08131 | 0.0813132207 |
| 전체 | \|v\| 피크 (≤ 12.471 V) | 8.07609223 V | 8.0761 | (한계 12.471) |

## 결과 2: Python 기준 모델
새 `stage2_reference.json`을 커밋본과 값별로 비교: 37개 값 중 18개가 끝자리에서 다르고, 가장 큰 차이는 6.2e-12다(T4b ωm 피크). 부동소수점 끝자리 차이이고, numpy 버전 차이가 원인 후보다(민혁 쪽 버전은 모름). 시험 판정에 쓰이는 값들은 소수점 10자리 이상 같다.

## 결론
희수 PC(R2026b Update 1)에서 stage2가 민혁 결과와 같게 재현된다. MATLAB 12개 항목이 커밋된 자리수에서 같고 모두 PASS, Python 기준값은 1e-11 이내로 같다.

## 메모 (검토 때 볼 것)
- 커밋된 CSV 형식(5자리, `true`)이 현재 `test_stage2_actuator`의 `writetable` 출력(15자리, `1`)과 다르다. 다른 방식으로 저장한 것으로 보인다. 결과에는 영향 없음.
- 이 재현은 커밋된 `J2_PMSM_Stage1.slx`를 그대로 썼다. stage1 빌드 스크립트로 새로 만든 모델로도 같은지는 이번에 보지 않았다(stage1 재현에서 빌드 모델의 시험값이 커밋본과 같았으므로 같을 것으로 예상, 미확인).

## 이 폴더의 파일
- 복사본: `stage1_motor/`, `stage2_actuator/*.m`, `verify_stage2.py`, `stage2_reference.json`(입력 기준값)
- MATLAB 결과: `stage2_actuator/stage2_test_results.csv`, `stage2_tests.png`, `J2_Actuator.slx`, `J2_Actuator_TestBench.slx`, `matlab_stdout.txt`
- Python 결과: `py_out/stage2_reference.json/.png`, `py_out/verify_stdout.txt`
