function run_repro_p2p
% Same calls as run_stage3_p2p.m (a script, so it cannot run inside a function), then gravity diagnosis.
here = fileparts(mfilename('fullpath')); cd(here); disp(version);
t0 = tic; make_p2p_trajectory(); run_p2p_ideal(); analyze_inertia_p2p(); fprintf('===== [p2p] OK %.1f s =====\n', toc(t0)); bdclose('all');
t0 = tic; diagnose_gravity_mismatch(); fprintf('===== [gravity] OK %.1f s =====\n', toc(t0));
end
