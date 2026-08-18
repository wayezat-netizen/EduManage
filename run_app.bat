@echo off
cd /d C:\internship\EduManage-1
rem Build-and-serve mode deliberately avoids Flutter's Chrome/DWDS debugger.
rem It is the reliable launcher for testing on this machine.
flutter build web --dart-define=SUPABASE_URL=https://zxjyjnucjkemyxrwhwgb.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_8sWEBn2bUDjHw09IfP3jTw_HLhQEgBC
if errorlevel 1 (
  echo Web build failed. Keep this window open and send its error text.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\serve_web.ps1"
