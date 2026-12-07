function probe_gen3
% PROBE_GEN3  Look at the original Gen3 throw model: solver settings and logged outputs.
src = 'D:/Capstone_design/SME_Capstone_git/models/original/Gen3_throw_baseline.slx';
inp = 'D:/Capstone_design/SME_Capstone_git/stage3_robot/baseline_input_decel.mat';
m = 'Gen3_throw_baseline'; load_system(src);
prm = {'Solver','SolverType','StopTime','MaxStep','MinStep','RelTol','AbsTol','FixedStep', ...
       'OutputOption','OutputTimes','Refine','SaveTime','SaveOutput','SignalLogging','ReturnWorkspaceOutputs', ...
       'LimitDataPoints','MaxDataPoints','Decimation'};
for k = 1:numel(prm)
    try, v = get_param(m,prm{k}); catch, v = '(n/a)'; end
    if isnumeric(v), v = mat2str(v); end
    fprintf('%-24s %s\n', prm{k}, v);
end
tw = find_system(m,'LookUnderMasks','all','FollowLinks','on','BlockType','ToWorkspace');
fprintf('\nTo Workspace blocks (%d):\n', numel(tw));
for k = 1:numel(tw)
    fprintf('  %s  var=%s fmt=%s dec=%s ts=%s\n', tw{k}, get_param(tw{k},'VariableName'), ...
        get_param(tw{k},'SaveFormat'), get_param(tw{k},'Decimation'), get_param(tw{k},'SampleTime'));
end
S = load(inp); fn = fieldnames(S);
in = Simulink.SimulationInput(m);
for k = 1:numel(fn), in = in.setVariable(fn{k}, S.(fn{k})); end
o = sim(in);
fprintf('\nOutputs:\n');
w = o.who;
for k = 1:numel(w)
    x = o.get(w{k});
    if isa(x,'timeseries'), fprintf('  %-20s timeseries N=%d dataSize=%s tmax=%g\n', w{k}, numel(x.Time), mat2str(size(x.Data)), x.Time(end));
    else, fprintf('  %-20s %s %s\n', w{k}, class(x), mat2str(size(x))); end
end
sat = find_system(m,'LookUnderMasks','all','FollowLinks','on','BlockType','Saturate');
fprintf('\nSaturation blocks (%d):\n', numel(sat));
for k = 1:numel(sat), fprintf('  %s U=%s L=%s\n', sat{k}, get_param(sat{k},'UpperLimit'), get_param(sat{k},'LowerLimit')); end
try, lg = o.logsout; fprintf('logsout: %s\n', strjoin(lg.getElementNames, ', ')); catch, fprintf('logsout: none\n'); end
try, yo = o.yout; fprintf('yout: %s\n', class(yo)); catch, end
close_system(m,0);
end
