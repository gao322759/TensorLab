% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('daqread'); h();
    fprintf('@@704:daqread\tNOERROR\t\n');
catch err
    fprintf('@@704:daqread\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('deployprefdir'); h();
    fprintf('@@705:deployprefdir\tNOERROR\t\n');
catch err
    fprintf('@@705:deployprefdir\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('parseSoapResponse'); h();
    fprintf('@@706:parseSoapResponse\tNOERROR\t\n');
catch err
    fprintf('@@706:parseSoapResponse\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('partialpath'); h();
    fprintf('@@707:partialpath\tNOERROR\t\n');
catch err
    fprintf('@@707:partialpath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('urlread'); h();
    fprintf('@@708:urlread\tNOERROR\t\n');
catch err
    fprintf('@@708:urlread\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('urlwrite'); h();
    fprintf('@@709:urlwrite\tNOERROR\t\n');
catch err
    fprintf('@@709:urlwrite\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('thingSpeakRead'); h();
    fprintf('@@710:thingSpeakRead\tNOERROR\t\n');
catch err
    fprintf('@@710:thingSpeakRead\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('thingSpeakWrite'); h();
    fprintf('@@711:thingSpeakWrite\tNOERROR\t\n');
catch err
    fprintf('@@711:thingSpeakWrite\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('arguments'); h();
    fprintf('@@712:arguments\tNOERROR\t\n');
catch err
    fprintf('@@712:arguments\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('break'); h();
    fprintf('@@713:break\tNOERROR\t\n');
catch err
    fprintf('@@713:break\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('case'); h();
    fprintf('@@714:case\tNOERROR\t\n');
catch err
    fprintf('@@714:case\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('catch'); h();
    fprintf('@@715:catch\tNOERROR\t\n');
catch err
    fprintf('@@715:catch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('checkSyntacticWarnings'); h();
    fprintf('@@716:checkSyntacticWarnings\tNOERROR\t\n');
catch err
    fprintf('@@716:checkSyntacticWarnings\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('classdef'); h();
    fprintf('@@717:classdef\tNOERROR\t\n');
catch err
    fprintf('@@717:classdef\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('continue'); h();
    fprintf('@@718:continue\tNOERROR\t\n');
catch err
    fprintf('@@718:continue\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('details'); h();
    fprintf('@@719:details\tNOERROR\t\n');
catch err
    fprintf('@@719:details\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('doclink'); h();
    fprintf('@@720:doclink\tNOERROR\t\n');
catch err
    fprintf('@@720:doclink\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('else'); h();
    fprintf('@@721:else\tNOERROR\t\n');
catch err
    fprintf('@@721:else\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('elseif'); h();
    fprintf('@@722:elseif\tNOERROR\t\n');
catch err
    fprintf('@@722:elseif\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('end'); h();
    fprintf('@@723:end\tNOERROR\t\n');
catch err
    fprintf('@@723:end\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('for'); h();
    fprintf('@@724:for\tNOERROR\t\n');
catch err
    fprintf('@@724:for\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('global'); h();
    fprintf('@@725:global\tNOERROR\t\n');
catch err
    fprintf('@@725:global\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('if'); h();
    fprintf('@@726:if\tNOERROR\t\n');
catch err
    fprintf('@@726:if\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javachk'); h();
    fprintf('@@727:javachk\tNOERROR\t\n');
catch err
    fprintf('@@727:javachk\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lists'); h();
    fprintf('@@728:lists\tNOERROR\t\n');
catch err
    fprintf('@@728:lists\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('message'); h();
    fprintf('@@729:message\tNOERROR\t\n');
catch err
    fprintf('@@729:message\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('metafunction'); h();
    fprintf('@@730:metafunction\tNOERROR\t\n');
catch err
    fprintf('@@730:metafunction\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('otherwise'); h();
    fprintf('@@731:otherwise\tNOERROR\t\n');
catch err
    fprintf('@@731:otherwise\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('parallel_function'); h();
    fprintf('@@732:parallel_function\tNOERROR\t\n');
catch err
    fprintf('@@732:parallel_function\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ParallelException'); h();
    fprintf('@@733:ParallelException\tNOERROR\t\n');
catch err
    fprintf('@@733:ParallelException\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('parfor'); h();
    fprintf('@@734:parfor\tNOERROR\t\n');
catch err
    fprintf('@@734:parfor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('persistent'); h();
    fprintf('@@735:persistent\tNOERROR\t\n');
catch err
    fprintf('@@735:persistent\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('precedence'); h();
    fprintf('@@736:precedence\tNOERROR\t\n');
catch err
    fprintf('@@736:precedence\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('return'); h();
    fprintf('@@737:return\tNOERROR\t\n');
catch err
    fprintf('@@737:return\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('script'); h();
    fprintf('@@738:script\tNOERROR\t\n');
catch err
    fprintf('@@738:script\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('spmd_feval'); h();
    fprintf('@@739:spmd_feval\tNOERROR\t\n');
catch err
    fprintf('@@739:spmd_feval\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('switch'); h();
    fprintf('@@740:switch\tNOERROR\t\n');
catch err
    fprintf('@@740:switch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('try'); h();
    fprintf('@@741:try\tNOERROR\t\n');
catch err
    fprintf('@@741:try\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('while'); h();
    fprintf('@@742:while\tNOERROR\t\n');
catch err
    fprintf('@@742:while\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gcmr'); h();
    fprintf('@@743:gcmr\tNOERROR\t\n');
catch err
    fprintf('@@743:gcmr\tCAUGHT\t%s\n', err.message);
end
