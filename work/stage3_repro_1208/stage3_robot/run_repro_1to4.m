function run_repro_1to4
% Stage-3 repro on 희수 PC, items 1-4 + 3a (no C compiler needed). Team scripts unmodified.
here = fileparts(mfilename('fullpath')); cd(here);
disp(version);
steps = {'slot',    @() build_stage3_slot();
         'slot_t',  @() test_stage3_slot('baseline_input_decel.mat');
         'p2p',     @() run_stage3_p2p();
         'gravity', @() diagnose_gravity_mismatch();
         'payload', @() build_stage3_payload();
         'payl_t',  @() test_stage3_payload('baseline_input_decel.mat');
         'ctc',     @() build_stage3_ctc_jr();
         'ctc_t',   @() test_stage3_ctc_jr()};
for k = 1:size(steps,1)
    t0 = tic; fprintf('\n===== [%s] start %s =====\n', steps{k,1}, datestr(now));
    try
        steps{k,2}();
        fprintf('===== [%s] OK %.1f s =====\n', steps{k,1}, toc(t0));
    catch e
        fprintf(2,'===== [%s] FAILED %.1f s: %s =====\n', steps{k,1}, toc(t0), getReport(e,'extended','hyperlinks','off'));
    end
    bdclose('all');
end
end
