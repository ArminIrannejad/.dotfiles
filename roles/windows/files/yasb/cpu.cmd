@echo off
rem Prints CPU load and actual clock as JSON for the YASB cpu widget.
rem busy = share of time busy, the same as psutil and htop.
rem ghz = Processor Frequency x % Processor Performance, like Task Manager's Speed.
setlocal
set "P=\Processor Information(_Total)"
rem Only the sample line starts with a quoted date (any char, then a digit).
for /f "tokens=2-4 delims=," %%a in ('typeperf -sc 1 "%P%\%% Processor Time" "%P%\Processor Frequency" "%P%\%% Processor Performance" ^| findstr /r /c:"^.[0-9]"') do (
    set "busy=%%~a" & set "freq=%%~b" & set "perf=%%~c"
)
for /f "delims=." %%x in ("%busy%") do set "busy=%%x"
for /f "delims=." %%x in ("%freq%") do set "freq=%%x"
for /f "delims=." %%x in ("%perf%") do set "perf=%%x"
set /a "tenths=(freq * perf + 5000) / 10000"
set /a "whole=tenths / 10, frac=tenths %% 10"
echo {"busy": %busy%, "ghz": "%whole%.%frac%"}
