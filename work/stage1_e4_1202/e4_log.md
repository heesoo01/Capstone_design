# stage1 수정 + E4 기록 (요청 2026-12-02, 실행 2026-12-08, 희수 PC)

요청: `prompts/stage1_수정_요청_1202.md`. 희수 결정 4가지(Kt 가정 유지, 과전류 감시만, docs/03 속도 여유 수정, E4 진행).

## 환경
- MATLAB 26.2.0.3433840 (R2026b) Update 1, `D:\MATLAB\R2026b\bin\matlab.exe`
- 팀 저장소 main `2972ca9`에서 갈래 `heesoo/stage1-review` (pull 전 작업 트리 깨끗)
- 원본 Gen3 모델 실행에 **Robotics System Toolbox Robot Library Data** 지원 패키지가 필요했다. 링크 겉모습 STL 8개를 `C:\ProgramData\MATLAB\SupportPackages\R2026b\...\kortex_description\meshes\`에서 찾는다. 처음엔 없어서 실행이 멈췄고(`Geometry/File Name is a file that does not exist`), 희수가 2026-12-08에 설치한 뒤 진행했다. 이 블록들은 File Solid, InertiaType Custom, Mass 0이라 동역학에 기여하지 않는다(질량은 별도 Inertia 블록).
- `stage3_robot/baseline_input_decel.mat`은 이제 팀 저장소에 있다(이전 CLAUDE.md는 "민혁 PC에만 있다"고 적혀 있었음).

## 1. Kt 4 % — 가정으로 기록
- `stage1_motor/j2_params.m` 15행 주석 끝에 대조 결과 추가(계산 줄은 그대로).
- `docs/03` 5절 Kt 행에 같은 내용 추가.

## 2. 과전류 감시
- 새 `stage1_motor/overcurrent_report.m` (t, iq, Imax) → `max_abs_iq_A`, `time_over_ms`(구간 합, 표본 유지 방식), `first_over_s`.
- `test_stage1_pmsm.m`: 시험마다 호출해 `stage1_overcurrent.csv`에 따로 기록. 기존 CSV 형식·9개 항목·assert는 그대로. 머리말 주석 2줄 추가.
- 회귀 확인(`regress/`에서 실행, 27초, 종료 코드 0):
  - `stage1_test_results.csv`가 커밋본과 **바이트 단위로 같다**(`cmp`).
  - `check_wiring.py ../build_stage1_pmsm.m`: WIRING MATCHES REFERENCE, 출력이 커밋된 `wiring_check.log`와 같다(BOM만 다름).
- 과전류 결과:

| 시험 | 최대 \|iq\| | Imax 초과 시간 | 처음 초과 |
|---|---|---|---|
| T1 | 10.000 A | 0 ms | — |
| T2 | 10.000 A | 0 ms | — |
| T3 | 97.004 A | **7.820 ms** | 5.681 ms |
| T4 | 10.000 A | 0 ms | — |
| T5 | 20.900 A (20.8999999) | 0 ms | — |

  예상(T3만 > 0)과 같다.

## 3. docs/03 속도 여유
- 4절 "최대 모터 속도" 행: 기준을 24 V 전압 한계 속도 4098 rpm(무부하, 429.10 rad/s 측정)으로, 여유 약 37 %, 6000 rpm은 참고. iq 10 A에서 약 3888 rpm → 약 34 %는 손계산이라고 표시.
- 4절 "해석상 주의"에 18 V 한 줄: 무부하 321.98 rad/s = 3074.6 rpm(측정), E4에서 |v| 8.08 V = 18 V 한계의 86 %(전압 제한 없음). 18 V·20.9 A 관절 최고 약 2.73 rad/s vs 요구 2.705 rad/s(여유 약 1 %)는 손계산이라고 표시.
- 5절 "모터 최대 속도" 행에 "(기계적 한계. 24 V에서 전압이 정하는 최고속도는 약 4098 rpm)".
- 고친 곳마다 "2026-12-02 희수 수정, 근거: stage1 평가".

## 4-1. 1 ms 기록 재생성 (`gen_trace_1ms.m`, 91초)
- 원본 모델(저장 안 함) + `baseline_input_decel.mat`. 출력 시각만 `SpecifiedOutputTimes`, `0:0.001:4`로 바꿈(`docs/01`과 같은 방식). solver VariableStepAuto, RelTol 1e-3, MaxStep auto 그대로.
- 모델에는 로깅 블록 `tau_joint`, `q_actual`, `qd_actual`만 있고 포화 전/후 토크를 따로 기록하지 않는다. CTC 포화 ±100 N·m에 전 관절 피크 29.75 N·m가 닿지 않으므로 두 토크 열에 같은 `tau_joint(:,2)`를 넣었다(기존 89표본 CSV도 두 열이 같다).

| 확인 | 결과 |
|---|---|
| 기본 실행(설정 그대로) vs 커밋 89표본 | 89행, 같은 시각, 차이 ≤ 4.97e-14 N·m (토크), 4.9e-15 (속도) |
| 1 ms 행 수 | 4,001(헤더 포함 4,002행), 간격 0.001 s, 중복 시각 없음 |
| 1 ms vs 89표본(보간) 최대 차이 | 토크 0.01290 N·m, 속도 6.258e-4 rad/s, 위치 5.034e-5 rad, 출력 0.03690 W → `docs/01` 15행과 같은 값 |
| 피크 토크 | 29.7483 N·m (`docs/03`: 29.75) |
| 최대 속도 | 2.7052 rad/s = 모터 2583.3 rpm (`docs/03`: 2583 rpm) |
| 최대/최소 출력 | 68.077 / −42.005 W (`docs/01`: 68.08 / 42.01) |
| 4 s RMS 토크 | 15.643 N·m (`docs/01`: 15.64) |

- `docs/01`은 "4,002개 시각"이라고 적었는데 이 기록은 시각 4,001개다. 헤더를 센 것인지는 확인하지 못했다.

## 4-2. 모터에 던지기 전류 넣기 (`e4_motor_drive.m`)
- 변환: `analysis/candidate_sizing_j2.py`와 같은 식. 구동(P > 1e-3 W)과 정지는 τ/(N·0.7), 회생(P < −1e-3 W)은 τ·0.7/N, 여기에 (Jm + J_WG)·N·q̈(q̈ = gradient). 부호: iq_cmd = s·Tm/Kt, ωm = s·N·q̇, s = −1. 입력 표: `e4_input_1ms.csv`.
- 변환 확인: iq 피크 10.039 A(t = 1.877 s), RMS 4.106 A, 4 s 유지 |iq| 3.034 A(스크립트 부호 −3.034) → `docs/03` 4절 10.0 / 4.1 / −3.0 A와 같다. ωm 피크 2583.3 rpm, q̈ 피크 10.22 rad/s²(`docs/03`: 10.2).
- 실행: `J2_PMSM_Stage1`(regress에서 원본 빌드 스크립트로 만든 것), free_rotor = 0, 0–4 s, 솔버는 모델 그대로(ode23t, MaxStep 1e-5). 24 V와 18 V(Vmax 9.353 V), 이득 그대로. 각 약 3–4초, 420,064점.
- 모델 입력 포트가 `Interpolate off`라 1 ms 표본은 다음 표본까지 유지된다(계단형). 그래서 기록된 ωm과 선형 보간한 ωm은 최대 1.02 rad/s 다르다(= q̈ 피크 × N × 1 ms).

| 항목 | 24 V | 18 V |
|---|---|---|
| Vmax | 12.471 V | 9.353 V |
| \|v\| 최대 (t = 2.075 s) | 8.078 V (**64.8 %**) | 8.078 V (**86.4 %**) |
| 전압 한계 걸린 시간 | 0 ms | 0 ms |
| iq 추종 오차 최대 | 2.681 A (t = 1.474 s) | 같음 |
| iq 추종 오차, 명령 계단 ±2 ms 제외 | 0.0772 A (t = 2.182 s) | 같음 |
| iq 추종 오차 RMS (0–4 s) | 0.0144 A | 같음 |
| id 최대 | 0 A | 0 A |
| 과전류 (`overcurrent_report`, Imax 20.9 A) | 최대 10.039 A, 0 ms | 같음 |
| Te − Kt·iq_cmd 최대 / RMS | 0.117 / 0.00063 N·m (모터축) | 같음 |

- 24 V와 18 V 결과가 같은 것은 두 경우 모두 전압 한계에 닿지 않아 제어기와 모터가 똑같이 동작했기 때문이다.
- **명령 계단**: iq 명령이 t = 1.474 s(−2.613 → −5.294 A)와 t = 3.019 s(1.487 → 3.035 A)에 뛴다. 둘 다 효율 분기가 바뀌는 순간이다(회생 ×0.7 ↔ 정지·구동 ÷0.7, 비율 ≈ 2.04). 최대 추종 오차 2.68 A와 Te 오차 0.117 N·m(관절 환산 ×100 = 11.7 N·m)는 이 계단 순간의 값이다. 계단 밖에서는 0.077 A.
- 채팅 쪽 예상: 24 V 전압 피크 8.1–8.4 V로 여유 → **맞음**(8.08 V). 18 V는 한계에 걸릴 수 있음 → **안 걸림**(86 %). 이 시험은 속도를 강제하고 baseline 전류(피크 10 A)를 쓴 것이라, 전류 20.9 A인 A-18이나 회전자 관성이 들어간 통합 모델과는 조건이 다르다.

## 5. 팀 저장소 커밋 (갈래 `heesoo/stage1-review`, push 완료)
1. `3c5b398` j2_params 주석
2. `a32d29e` overcurrent_report.m + test_stage1_pmsm.m
3. `a8e9e6f` docs/03
4. `b8125aa` data/joint2_baseline_trace_1ms.csv + data/README.md
5. `e45832b` stage1_motor/results/stage1_e4_summary.csv, stage1_e4_throw_drive.png, results/README.md

`*.slxc`, `slprj/`는 올리지 않았다. `stage1_motor/results/J2_PMSM_Stage1.slx`는 팀 저장소 안에서 빌드하지 않아 바뀌지 않았다. PR #7: https://github.com/RAMS-Capstone/SME_Capstone/pull/7 (2026-12-08 열림, 병합은 민혁).

## 이 폴더의 파일
- `regress/`: 수정한 stage1 스크립트로 `run_stage1` 다시 돌린 결과, `verification/wiring_stdout.txt`
- `probe_gen3.m`(원본 모델 설정 확인), `gen_trace_1ms.m`, `joint2_baseline_trace_1ms.csv`, `joint2_trace_default_rerun.csv`, `trace_1ms_check.csv`, `trace_stdout.txt`
- `e4_motor_drive.m`, `e4_input_1ms.csv`, `e4_conversion_check.csv`, `e4_summary.csv`, `e4_throw_drive.png`, `e4_stdout.txt`
