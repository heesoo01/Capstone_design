function R = eval_stage1
% EVAL_STAGE1  Measurement-only runs of J2_PMSM_Stage1 for new conditions (no asserts, no
% pass/fail). Parameters are changed only by overriding the model-workspace variable 'p'
% per run; j2_params.m and build_stage1_pmsm.m are the unmodified team copies.
%   E1  free rotor, +10 A step at 1 ms, Vmax = 0.9*Vdc/sqrt(3) and Vdc/sqrt(3)  -> top speed
%   E2  Vdc = 24 vs 18 V (gains unchanged), scenarios T1, T2, T4 of test_stage1_pmsm
%   E3  Rs 25 C vs 155 C (0.0705 Ohm, motor only; Kp/Ki/Kaw stay 25 C), scenarios T1, T2
% Run build_stage1_pmsm first. Output: eval_results.csv, eval_E1.png, eval_E2.png, eval_E3.png
m = 'J2_PMSM_Stage1'; load_system(m);
p0 = j2_params();                         % 25 C, 24 V, gains from 25 C Rs

% scenarios: same inputs as test_stage1_pmsm table S (T1, T2, T4) + E1 step
S.T1 = {6e-3, [0 1e-3 6e-3; 0 10 10],          [0 6e-3; 0 0],         0};
S.T2 = {6e-3, [0 1e-3 6e-3; 0 10 10],          [0 6e-3; 270.5 270.5], 0};
S.T4 = {0.3,  [0 1e-3 0.15 0.3; 0 10 -10 -10], [0 0.3; 0 0],          1};
S.E1 = {0.15, [0 1e-3 0.15; 0 10 10],          [0 0.15; 0 0],         1};
S.E1long = {0.3, [0 1e-3 0.3; 0 10 10],        [0 0.3; 0 0],          1};  % plateau check only

% parameter sets
P.base   = p0;
P.Vmax10 = p0; P.Vmax10.Vmax = p0.Vdc/sqrt(3);
P.V18    = p0; P.V18.Vdc = 18; P.V18.Vmax = 0.9*18/sqrt(3);
P.hot    = p0; P.hot.Rs = 0.0705;     % gains already computed from 25 C Rs in p0

runs = { % case label, param set, scenario
 'E1_Vmax0.9',   'base',   'E1';   'E1_Vmax0.9',   'base',   'E1long';
 'E1_Vmax1.0',   'Vmax10', 'E1';   'E1_Vmax1.0',   'Vmax10', 'E1long';
 'E2_24V',       'base',   'T1';   'E2_24V',       'base',   'T2';   'E2_24V', 'base', 'T4';
 'E2_18V',       'V18',    'T1';   'E2_18V',       'V18',    'T2';   'E2_18V', 'V18',  'T4';
 'E3_25C',       'base',   'T1';   'E3_25C',       'base',   'T2';
 'E3_155C',      'hot',    'T1';   'E3_155C',      'hot',    'T2' };

R = table(); logs = struct();
for k = 1:size(runs,1)
    [lab,pn,sn] = runs{k,:}; p = P.(pn); [T,ic,wv,free] = S.(sn){:};
    u1 = setinterpmethod(timeseries(ic(2,:)',ic(1,:)'),'zoh');
    u2 = setinterpmethod(timeseries(wv(2,:)',wv(1,:)'),'zoh');
    ds = Simulink.SimulationData.Dataset; ds = ds.addElement(u1,'iq_cmd'); ds = ds.addElement(u2,'wm_imposed');
    in = Simulink.SimulationInput(m); in = in.setExternalInput(ds);
    in = in.setVariable('p',p,'Workspace',m);
    in = in.setVariable('free_rotor',free,'Workspace',m);
    in = in.setModelParameter('StopTime',num2str(T));
    out = sim(in);
    t = out.stage1_log.Time; d = out.stage1_log.Data;
    id = d(:,1); iq = d(:,2); wm = d(:,4); vd = d(:,5); vq = d(:,6); vdr = d(:,9); vqr = d(:,10); vmag = d(:,11);

    x = struct();
    x.case = string(lab); x.Vdc = p.Vdc; x.Vmax = p.Vmax; x.Rs = p.Rs; x.Kp = p.Kp; x.Ki = p.Ki; x.Kaw = p.Kaw;
    x.scenario = string(sn); x.T_s = T;
    sat = abs(vqr - vq) > 1e-3 | abs(vdr - vd) > 1e-3;           % voltage limit active
    x.vlimit_active_ms = sum(diff(t).*sat(1:end-1))*1e3;
    x.vmag_max_V = max(vmag);
    x.id_maxabs_A = max(abs(id));
    if any(strcmp(sn,{'T1','T2'}))
        x.rise_10_90_ms = (tcross(t,iq,9) - tcross(t,iq,1))*1e3;
        x.overshoot_pct = (max(iq) - 10)/10*100;
        x.iq_at_0p5ms_after_step_A = interp1(t,iq,1e-3+0.5e-3);
        x.iq_at_1ms_after_step_A   = interp1(t,iq,1e-3+1e-3);
        x.iq_at_2ms_after_step_A   = interp1(t,iq,1e-3+2e-3);
        x.iq_final_A = iq(end);
    else
        x.rise_10_90_ms = NaN; x.overshoot_pct = NaN;
        x.iq_at_0p5ms_after_step_A = NaN; x.iq_at_1ms_after_step_A = NaN; x.iq_at_2ms_after_step_A = NaN;
        x.iq_final_A = iq(end);
    end
    x.wm_peak_rad_s = max(wm); x.wm_peak_rpm = max(wm)*60/(2*pi);
    x.wm_end_rad_s = wm(end);
    x.rpm_per_V = x.wm_peak_rpm/p.Vdc;
    x.wm_at_0p10s_rad_s = NaN; if T >= 0.1, x.wm_at_0p10s_rad_s = interp1(t,wm,0.1); end
    R = [R; struct2table(x)]; %#ok<AGROW>
    logs.(matlab.lang.makeValidName([lab '_' sn])) = struct('t',t,'iq',iq,'wm',wm,'vmag',vmag,'Vmax',p.Vmax);
    fprintf('%-12s %-7s done (%d pts)\n', lab, sn, numel(t));
end

% E1 extra numbers (not simulation): datasheet comparison
ds_nl_rpm = 4720; ds_kn = 198; ds_cont = 0.438;
R.ds_noload_rpm = repmat(ds_nl_rpm,height(R),1);
R.pct_vs_ds_noload = (R.wm_peak_rpm - ds_nl_rpm)/ds_nl_rpm*100;
R.pct_vs_ds_kn = (R.rpm_per_V - ds_kn)/ds_kn*100;
R.pct_vs_ds_noload(~startsWith(R.case,"E1")) = NaN; R.pct_vs_ds_kn(~startsWith(R.case,"E1")) = NaN;
R.ds_noload_rpm(~startsWith(R.case,"E1")) = NaN;
disp(R); writetable(R,'eval_results.csv');
KtIN = p0.Kt*p0.IN;
fprintf('Kt*IN = %.6f N*m (Kt %.6f N*m/A, IN %.4f A amplitude), datasheet continuous %.3f N*m, %+.2f %%\n', ...
        KtIN, p0.Kt, p0.IN, ds_cont, (KtIN-ds_cont)/ds_cont*100);
writetable(table(p0.Kt,p0.IN,KtIN,ds_cont,(KtIN-ds_cont)/ds_cont*100, ...
   'VariableNames',{'Kt_Nm_per_A','IN_A_amp','Kt_x_IN_Nm','datasheet_cont_Nm','pct_diff'}),'eval_E1_torque.csv');

% figures
f = figure('Visible','off','Position',[50 50 900 500]);
a = logs.E1_Vmax0_9_E1long; b = logs.E1_Vmax1_0_E1long;
plot(a.t,a.wm*60/(2*pi),b.t,b.wm*60/(2*pi)); yline(ds_nl_rpm,'k--'); grid on; xline(0.15,'r:');
legend('Vmax = 0.9 Vdc/\surd3','Vmax = Vdc/\surd3','datasheet no-load 4720 rpm','0.15 s','Location','southeast');
xlabel('time (s)'); ylabel('rpm'); title('E1: free rotor, iq = +10 A, 24 V');
exportgraphics(f,'eval_E1.png','Resolution',130); close(f);

f = figure('Visible','off','Position',[50 50 1100 900]); tiledlayout(3,2);
for sn = ["T1","T2"]
    a = logs.("E2_24V_"+sn); b = logs.("E2_18V_"+sn);
    nexttile; plot(a.t*1e3,a.iq,b.t*1e3,b.iq,'--'); grid on; ylabel('iq (A)'); title("E2 "+sn+" iq"); legend('24 V','18 V','Location','southeast');
    nexttile; plot(a.t*1e3,a.vmag,b.t*1e3,b.vmag,'--'); yline(a.Vmax,'b:'); yline(b.Vmax,'r:'); grid on; ylabel('|v| (V)'); title("E2 "+sn+" |v|");
end
a = logs.E2_24V_T4; b = logs.E2_18V_T4;
nexttile([1 2]); plot(a.t,a.wm,b.t,b.wm,'--'); grid on; xlabel('s'); ylabel('\omega_m (rad/s)'); title('E2 T4 speed'); legend('24 V','18 V');
exportgraphics(f,'eval_E2.png','Resolution',130); close(f);

f = figure('Visible','off','Position',[50 50 1100 450]); tiledlayout(1,2);
for sn = ["T1","T2"]
    a = logs.("E3_25C_"+sn); b = logs.("E3_155C_"+sn);
    nexttile; plot(a.t*1e3,a.iq,b.t*1e3,b.iq,'--'); grid on; xlabel('ms'); ylabel('iq (A)');
    title("E3 "+sn+" iq (gains at 25 C)"); legend('Rs 25 C','Rs 155 C','Location','southeast');
end
exportgraphics(f,'eval_E3.png','Resolution',130); close(f);
end

function tc = tcross(t,y,level)
k = find(y >= level, 1);
if isempty(k) || k == 1, tc = NaN; return; end
tc = t(k-1) + (level - y(k-1))*(t(k)-t(k-1))/(y(k)-y(k-1));
end
