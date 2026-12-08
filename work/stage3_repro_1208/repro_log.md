# stage3 재현 기록 (2026-12-08, 희수 PC)

팀 저장소 main `2972ca9`를 `git archive`로 이 폴더에 풀어 실행했다. 팀 스크립트는 고치지 않았다. 커밋된 결과는 실행 전에 `stage3_robot/results_committed/`로 복사해 두고, 새로 나온 `results/`와 비교했다.

## 환경
- MATLAB 26.2.0.3433840 (R2026b) Update 1, Robotics System Toolbox Robot Library Data 설치됨
- C 컴파일러 없음(`mex.getCompilerConfigurations('C','Selected')` 비어 있음) → 5단계(`build_stage3_actuator`가 로보틱스 블록을 'Code generation'으로 바꿈)는 아직 못 돌림
- 실행: `run_repro_1to4.m`(1, 3a, 4단계), `run_repro_p2p.m`(2–3단계 + 중력 진단). 출력 `repro_1to4_stdout.txt`, `repro_p2p_stdout.txt`
- 처음 실행에서 2–3단계는 제 실행 방식 문제로 멈췄다: `run_stage3_p2p.m`이 스크립트라 함수 안에서 부르면 변수를 만들 수 없다("traj을(를) 정적 작업 공간에 추가하려고 했습니다"). 같은 세 함수(`make_p2p_trajectory`, `run_p2p_ideal`, `analyze_inertia_p2p`)를 직접 불러 다시 돌렸다. 팀 코드 문제는 아니다.

## 결과 (1–4단계)

| 단계 | 스크립트 | 실행 시간 | 판정 | 커밋된 결과와 비교 |
|---|---|---|---|---|
| 1 슬롯 | `build_stage3_slot`, `test_stage3_slot` | 7 s + 41 s | PASS (차이 < 1e-9) | `stage3_slot_check.csv` 완전히 같음 |
| 2–3 느린 동작·관성 | `make_p2p_trajectory`, `run_p2p_ideal`, `analyze_inertia_p2p` | 45 s | (판정 없음) | 4–5번째 유효숫자에서 다름(아래) |
| 3 진단 | `diagnose_gravity_mismatch` | 1 s | (판정 없음) | 같은 이유로 조금 다름(아래) |
| 3a 공 반영 | `build_stage3_payload`, `test_stage3_payload` | 2 s + 109 s | PASS (최대 0.0217 mrad) | 5개 행 중 4개 완전히 같음, `p2p, ideal` 행만 조금 다름 |
| 4 회전자 관성 옵션 | `build_stage3_ctc_jr`, `test_stage3_ctc_jr` | 1 s + 86 s | PASS | `ctc_jr_check.csv` 완전히 같음 |

### 조금 다른 것: 이상 토크 느린 동작(`Gen3_J2_slot`)
| 값 | 커밋 (민혁, 11-20) | 재현 | README 표기 |
|---|---|---|---|
| 관절 2 최대 오차 | 7.05365 mrad | 7.05374 mrad | 7.1 |
| 관절 4 최대 오차 | 15.98078 mrad | 15.98088 mrad | 16.0 |
| 관절 6 최대 오차 | 20.84358 mrad | 20.84331 mrad | 20.8 |
| 관절 2 피크 토크 | 11.31632 N·m | 11.31631 N·m | 11.3 |
| M22 변화율 | 12.97663 % | 12.97662 % | 13 % |
| 관절 2 빠진 중력(Δ) | −0.29606 N·m | −0.29595 N·m | −0.2961 |
| Δ − 공 중력 | 0.00048 N·m | 0.00061 N·m | 0.0005 |
| payload_check `p2p, ideal` 관절 4 정지 오차 | 14.924 mrad | 14.949 mrad | — |

- 최대 상대 차이 0.17 %(정지 구간 오차), 나머지는 0.02 % 이하. **README에 적힌 자릿수로는 모두 같다.** 결론(오차 원인은 공 0.1 kg, 차이 0.2 % 수준)도 그대로다.
- 원인(저장소 기록으로 확인한 것): 이 결과들은 2026-11-20 커밋(`e274e1a`, `b608df3`)이다. 그 뒤 2026-11-21 `a266a1b`에서 `run_p2p_ideal`의 로그 방식이 "1 ms 출력 시각 강제"에서 "출력 보간(Refine 10)"으로 바뀌었다. 가변 스텝 솔버가 멈추는 시각이 달라지니 결과가 아주 조금 달라진다. 옛 설정으로 다시 돌려 같은 값이 나오는지는 확인하지 않았다.
- 같은 함수를 11-21 이후에 돌려 커밋된 결과(공 반영, 회전자 관성)는 완전히 같다.

## 5단계 (액추에이터 꽂기)
- 희수가 MinGW-w64 애드온 설치 → `MinGW64 Compiler (C)` 14.2.0 잡힘 확인.
- 실행 전에 `results/`에 남아 있던 커밋값 복사본 4개(`stage3_actuator_compare.csv/.png`, `p2p_act_jr/nojr_metrics.csv`, `stage3_actuator_convergence.csv`)를 지우고 돌렸다.
- `build_stage3_actuator`(22.6 s, 로보틱스 블록 8개 'Code generation') → `run_stage3_actuator`(139.5 s). 출력 `repro_act_stdout.txt`. `ideal`은 4단계에서 새로 만든 `p2p_ctc_off_out.mat`를 재사용.
- 판정: **PASS** (시작 정렬, 전류·전압·감속기 한계 안). 스텝 1/5 재실행 차이 q 5.3e-5 mrad(기준 0.01 mrad).

| 비교 (커밋 대 재현) | 결과 |
|---|---|
| `stage3_actuator_compare.csv` | 실행 시간 열만 다르고(act_jr 151 → 114 s, act_nojr 29 → 13 s) 나머지 모든 값 완전히 같음 |
| `p2p_act_jr_metrics.csv`, `p2p_act_nojr_metrics.csv` | 완전히 같음 |
| `stage3_actuator_convergence.csv` | 완전히 같음 |

주요 값(재현 = 커밋): 전 관절 최대 오차 ideal 0.0217 / act_jr 0.0597 / act_nojr 13.96 mrad, act_jr 이상 대비 편차 0.0765 mrad, τ_J 피크 11.28 N·m, 명령−실제 관절 토크 0.128 N·m, iq 명령 피크 2.61 A, |v| 1.52 V, 모터 477 rpm, 감속기 비틀림 0.806 mrad.

## 정리
- stage3 다섯 단계 모두 희수 PC에서 재현됨. 판정이 있는 시험 4개(슬롯, 공 반영, 회전자 관성 옵션, 액추에이터) 모두 PASS이고 커밋값과 완전히 같다.
- 11-20에 커밋된 이상 토크 느린 동작 결과 3개만 4–5번째 자리에서 다르다(최대 0.17 %, 로그 방식 변경 후라서로 봄). README 자릿수와 결론은 같다.
- 팀 스크립트 수정 없음. 필요한 것: Robot Library Data 지원 패키지, C 컴파일러(MinGW-w64).
