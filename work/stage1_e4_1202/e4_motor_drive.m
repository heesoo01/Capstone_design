function S = e4_motor_drive
% E4_MOTOR_DRIVE  Drive the stage-1 motor with the real throw current (E4-2, 2026-12-02 request).
%   Joint torque/speed (1 ms trace) -> motor iq command and motor speed, exactly as
%   analysis/candidate_sizing_j2.py does it (eta_f = eta_b = 0.7, 25 C, rotor + WG inertia term),
%   then the stage-2 sign convention: iq_cmd = s*Tm/Kt, wm = s*N*qd, s = -1.
%   Model: J2_PMSM_Stage1 (built by the unmodified build_stage1_pmsm in regress/), free_rotor = 0.
%   Cases: 24 V and 18 V (Vmax 0.9*Vdc/sqrt3), PI gains unchanged.
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'regress'));                 % j2_params, overcurrent_report, model
m = 'J2_PMSM_Stage1'; load_system(fullfile(here,'regress',[m '.slx']));
p0 = j2_params();

% ---------------- joint -> motor (candidate_sizing_j2.py, motor ECi52_180W_24V_574741, N = 100) ----
T = readtable(fullfile(here,'joint2_baseline_trace_1ms.csv'));
t = T.Time_s; tau = T.TorqueApplied_Nm; w = T.ActualVelocity_rad_s;
keep = [true; diff(t) > 1e-9]; t = t(keep); tau = tau(keep); w = w(keep);
alpha = gradient(w, t);                            % same as numpy.gradient on a uniform grid
N = p0.N; eta_f = 0.7; eta_b = 0.7; P_STATIC = 1e-3;
Jm = p0.Jm + p0.JWG;                               % 170e-7 + 0.079e-4 (script: m["J"] + J_WG)
P = tau.*w; drive = P > P_STATIC; regen = P < -P_STATIC;
T_load = tau./(N*eta_f);                           % drive and static (conservative)
T_load(regen) = tau(regen)*eta_b/N;
Tm = T_load + Jm*N*alpha;                          % joint-sign motor torque, as in the script
iq_mag_script = Tm/p0.Kt;                          % script's iq (no sign convention)
s = p0.s;
iq_cmd = s*Tm/p0.Kt;                               % stage-2 convention
wm = s*N*w;
conv.iq_peak_abs_A = max(abs(iq_cmd));
conv.iq_peak_t_s = t(find(abs(iq_cmd) == conv.iq_peak_abs_A, 1));
conv.iq_rms_A = sqrt(trapz(t, iq_cmd.^2)/(t(end)-t(1)));
conv.iq_end_A = iq_cmd(end); conv.iq_end_script_A = iq_mag_script(end);
conv.wm_peak_abs_rad_s = max(abs(wm)); conv.wm_peak_rpm = conv.wm_peak_abs_rad_s*60/(2*pi);
conv.alpha_peak_rad_s2 = max(abs(alpha)); conv.n_samples = numel(t);
disp(conv); writetable(struct2table(conv),'e4_conversion_check.csv');
writetable(table(t, tau, w, alpha, Tm, iq_cmd, wm, 'VariableNames', ...
   {'Time_s','tau_joint_Nm','qd_rad_s','qdd_est_rad_s2','Tm_jointsign_Nm','iq_cmd_A','wm_rad_s'}), 'e4_input_1ms.csv');

% ---------------- run the motor ----------------
cases = {'24V', 24; '18V', 18};
S = table(); logs = struct();
for k = 1:size(cases,1)
    p = p0; p.Vdc = cases{k,2}; p.Vmax = 0.9*p.Vdc/sqrt(3);
    u1 = timeseries(iq_cmd, t); u2 = timeseries(wm, t);   % linear interpolation between 1 ms samples
    ds = Simulink.SimulationData.Dataset; ds = ds.addElement(u1,'iq_cmd'); ds = ds.addElement(u2,'wm_imposed');
    in = Simulink.SimulationInput(m); in = in.setExternalInput(ds);
    in = in.setVariable('p',p,'Workspace',m); in = in.setVariable('free_rotor',0,'Workspace',m);
    in = in.setModelParameter('StopTime',num2str(t(end)));
    tic; out = sim(in); el = toc;
    tl = out.stage1_log.Time; d = out.stage1_log.Data;
    id = d(:,1); iq = d(:,2); Te = d(:,3); wml = d(:,4); vd = d(:,5); vq = d(:,6);
    iqr = d(:,8); vdr = d(:,9); vqr = d(:,10); vmag = d(:,11);
    e = iq - iqr; dt = diff(tl);
    x = struct(); x.case = string(cases{k,1}); x.Vdc = p.Vdc; x.Vmax_V = p.Vmax;
    x.Kp = p.Kp; x.Ki = p.Ki; x.Kaw = p.Kaw; x.Imax_A = p.Imax; x.sim_s = el; x.n_points = numel(tl);
    x.iq_err_max_A = max(abs(e)); x.iq_err_max_t_s = tl(find(abs(e) == x.iq_err_max_A, 1));
    x.iq_err_rms_A = sqrt(sum(0.5*(e(1:end-1).^2 + e(2:end).^2).*dt)/(tl(end)-tl(1)));
    jumps = t([false; abs(diff(iq_cmd)) > 0.5]);           % command steps (efficiency-branch switch)
    nearj = false(size(tl)); for tj = jumps', nearj = nearj | (tl >= tj - 2e-3 & tl <= tj + 2e-3); end
    x.n_cmd_steps = numel(jumps); x.cmd_step_times_s = strjoin(string(jumps'), ' ');
    ex = abs(e); ex(nearj) = 0;
    x.iq_err_max_excl_steps_A = max(ex); x.iq_err_max_excl_steps_t_s = tl(find(ex == x.iq_err_max_excl_steps_A, 1));
    x.id_max_abs_A = max(abs(id));
    x.vmag_max_V = max(vmag); x.vmag_max_pct_of_limit = x.vmag_max_V/p.Vmax*100;
    x.vmag_max_t_s = tl(find(vmag == x.vmag_max_V, 1));
    sat = abs(vqr - vq) > 1e-3 | abs(vdr - vd) > 1e-3;
    x.vlimit_active_ms = sum(dt.*sat(1:end-1))*1e3;
    if any(sat), x.vlimit_first_s = tl(find(sat,1)); x.vlimit_last_s = tl(find(sat,1,'last'));
    else, x.vlimit_first_s = NaN; x.vlimit_last_s = NaN; end
    oc = overcurrent_report(tl, iq, p.Imax);
    x.oc_max_abs_iq_A = oc.max_abs_iq_A; x.oc_time_over_ms = oc.time_over_ms; x.oc_first_over_s = oc.first_over_s;
    Tcmd = p.Kt*iqr; eT = Te - Tcmd;                       % motor-side torque, command vs produced
    x.Te_err_max_Nm = max(abs(eT));
    x.Te_err_rms_Nm = sqrt(sum(0.5*(eT(1:end-1).^2 + eT(2:end).^2).*dt)/(tl(end)-tl(1)));
    x.Te_err_max_jointequiv_Nm = x.Te_err_max_Nm*N;        % x N, no efficiency
    x.wm_check_maxdiff = max(abs(wml - interp1(t, wm, tl)));
    S = [S; struct2table(x)]; %#ok<AGROW>
    logs.(['c' cases{k,1}]) = struct('t',tl,'iq',iq,'iqr',iqr,'vmag',vmag,'Vmax',p.Vmax,'wm',wml,'e',e);
    fprintf('%s done: %d points, %.1f s\n', cases{k,1}, numel(tl), el);
end
disp(S); writetable(S,'e4_summary.csv');

% ---------------- figures ----------------
a = logs.c24V; b = logs.c18V;
f = figure('Visible','off','Position',[50 50 1100 1000]); tiledlayout(4,1);
nexttile; plot(t, iq_cmd, 'k', a.t, a.iq, '--', b.t, b.iq, ':'); grid on; ylabel('iq (A)');
legend('command','actual 24 V','actual 18 V','Location','best'); title('E4: joint-2 throw current into the stage-1 motor (speed imposed)');
nexttile; plot(a.t, a.e, b.t, b.e); grid on; ylabel('iq - iq_{cmd} (A)'); legend('24 V','18 V');
nexttile; plot(a.t, a.vmag, b.t, b.vmag); yline(a.Vmax,'b:'); yline(b.Vmax,'r:'); grid on; ylabel('|v| (V)');
legend('24 V','18 V','limit 24 V','limit 18 V','Location','best');
nexttile; plot(t, wm*60/(2*pi)); grid on; ylabel('\omega_m (rpm)'); xlabel('time (s)');
exportgraphics(f,'e4_throw_drive.png','Resolution',130); close(f);
close_system(m,0);
end
