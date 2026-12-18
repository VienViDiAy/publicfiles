@echo off
setlocal EnableExtensions DisableDelayedExpansion
title One-click GitHub Sync

rem Place this batch file in the root of the existing Git repository.
cd /d "%~dp0" || goto :fail

echo ==========================================
echo   ONE-CLICK GITHUB SYNC
echo   Folder: %CD%
echo ==========================================
echo.

where git >nul 2>&1 || (echo ERROR: Git is not installed or not in PATH. & goto :fail)
git rev-parse --is-inside-work-tree >nul 2>&1 || (echo ERROR: This is not a Git repository. & goto :fail)
git remote get-url origin >nul 2>&1 || (echo ERROR: No GitHub remote named origin. & goto :fail)

set "BRANCH="
for /f "delims=" %%B in ('git symbolic-ref --quiet --short HEAD 2^>nul') do set "BRANCH=%%B"
if not defined BRANCH (echo ERROR: Cannot detect a current Git branch. & goto :fail)
echo Branch: %BRANCH%
echo.

echo [1/4] Stage changed, new and deleted files...
git add -A || goto :fail

echo [2/4] Commit local changes, if any...
git diff --cached --quiet
if errorlevel 2 goto :fail
if errorlevel 1 (
    git commit -m "Sync local changes" || goto :fail
) else (
    echo No new local changes to commit.
)

echo [3/4] Download updates from origin...
git fetch origin || goto :fail

git show-ref --verify --quiet "refs/remotes/origin/%BRANCH%"
if not errorlevel 1 (
    echo Integrating remote updates...
    git pull --rebase origin "%BRANCH%" || goto :conflict
) else (
    echo Remote branch does not exist yet; preparing first push.
)

echo [4/4] Push to GitHub...
git push -u origin "%BRANCH%" || goto :fail

echo.
echo ==========================================
echo SUCCESS: Local folder synced to GitHub.
echo ==========================================
git status --short
goto :end

:conflict
echo.
echo ERROR: Git pull/rebase failed, possibly due to a conflict.
echo Resolve conflicts and run: git rebase --continue
echo Or cancel the rebase with: git rebase --abort
echo No push was attempted.
goto :end

:fail
echo.
echo ERROR: Sync stopped. Review the messages above.
echo No force push or reset was performed.

:end
echo.
pause
endlocal
