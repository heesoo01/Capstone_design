function r = vq_check
% VQ_CHECK  Copy of compare_stage1_simscape (same inputs, same models) that splits the vq
% difference into (a) whole run and (b) run without +-1 ms around the iq-command steps
% (t = 1 ms: 0 -> 10 A, t = 0.15 s: 10 -> -10 A). Run build_stage1_pmsm and
% build_stage1_simscape_ref first. Output: vq_check.csv, vq_check.png
T = 0.3; ic = [0 1e-3 0.15 T; 0 10 -10 -10];
u = setinterpmethod(timeseries(ic(2,:)',ic(1,:)'),'zoh');
z = setinterpmethod(timeseries([0;0],[0;T]),'zoh');

m1 = 'J2_PMSM_Stage1'; load_system(m1);
ds = Simulink.SimulationData.Dataset; ds = ds.addElement(u,'iq_cmd'); ds = ds.addElement(z,'wm_imposed');
in = Simulink.SimulationInput(m1); in = in.setExternalInput(ds);
in = in.setVariable('free_rotor',1,'Workspace',m1); in = in.setModelParameter('StopTime',num2str(T));
o1 = sim(in); t1 = o1.stage1_log.Time; d1 = o1.stage1_log.Data;   % id iq Te wm vd vq ...

m2 = 'J2_PMSM_SimscapeRef'; load_system(m2);
ds2 = Simulink.SimulationData.Dataset; ds2 = ds2.addElement(u,'iq_cmd');
in2 = Simulink.SimulationInput(m2); in2 = in2.setExternalInput(ds2);
in2 = in2.setModelParameter('StopTime',num2str(T));
o2 = sim(in2); t2 = o2.ref_log.Time; d2 = o2.ref_log.Data;        % id iq wm vd vq theta

tc = unique([t1; t2]); tc = tc(tc <= T);              % same grid as compare_stage1_simscape
I = @(t,y) interp1(t,y,tc,'linear');
e = I(t1,d1(:,6)) - I(t2,d2(:,5));                    % vq hand-built - vq Simscape
steps = [1e-3 0.15]; win = 1e-3;
near = false(size(tc)); for s = steps, near = near | abs(tc - s) <= win; end

[r.vq_maxdiff_all_V, k1]   = max(abs(e));          r.t_at_max_all_s = tc(k1);
ef = abs(e); ef(near) = 0;
[r.vq_maxdiff_excl_V, k2]  = max(ef);              r.t_at_max_excl_s = tc(k2);
w1 = abs(tc - steps(1)) <= win; w2 = abs(tc - steps(2)) <= win;
r.vq_maxdiff_win_1ms_V   = max(abs(e(w1)));
r.vq_maxdiff_win_150ms_V = max(abs(e(w2)));
r.n_points_hand = numel(t1); r.n_points_simscape = numel(t2);
p = j2_params(); r.Kp_times_10A_V = p.Kp*10; r.Kp_times_20A_V = p.Kp*20;
disp(r); writetable(struct2table(r),'vq_check.csv');

f = figure('Visible','off','Position',[50 50 1100 800]); tiledlayout(3,1);
nexttile; plot(tc,e); grid on; ylabel('vq diff (V)'); title('vq hand-built - vq Simscape, whole run');
xline(steps,'r:');
nexttile; plot(tc*1e3,e); grid on; xlim([0 3]); ylabel('V'); title('zoom 0-3 ms (step at 1 ms)'); xlabel('ms');
nexttile; plot(tc*1e3,e); grid on; xlim([148 153]); ylabel('V'); title('zoom 148-153 ms (step at 150 ms)'); xlabel('ms');
exportgraphics(f,'vq_check.png','Resolution',130); close(f);
close_system(m1,0); close_system(m2,0);
end
