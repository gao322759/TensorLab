@echo off
setlocal
cd /d F:\软件开发\TensorLab
set DONE=F:\软件开发\TensorLab\docs\review\2026-12-08-failed-run-vars-binding\done_fix1.txt
set LOG=F:\软件开发\TensorLab\docs\review\2026-12-08-failed-run-vars-binding\build_fix1.log
>"%DONE%" echo STARTED
>>"%DONE%" echo CMD=cargo build -j 1 -p tl-cli -p tl-mcp-server
"C:\Users\admin\.cargo\bin\cargo.exe" build -j 1 -p tl-cli -p tl-mcp-server > "%LOG%" 2>&1
>>"%DONE%" echo EXIT=%ERRORLEVEL%
endlocal
