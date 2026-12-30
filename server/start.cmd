@echo off
rem Starts the MCP server with the first Python 3.9+ on PATH that really runs: "python3" is often
rem missing on Windows or only a link to the Microsoft Store. macOS and Linux use "start".
for /f "delims=" %%P in ('where $PATH:python3 $PATH:python $PATH:py 2^>nul') do (
  call "%%P" -c "import sys; sys.exit(sys.version_info < (3, 9))" <nul >nul 2>nul && (
    call "%%P" "%~dp0shortkey.py" %*
    exit /b
  )
)
echo [shortkey] Python 3.9 or newer was not found on PATH. Install it: winget install Python.Python.3.13 1>&2
exit /b 1
