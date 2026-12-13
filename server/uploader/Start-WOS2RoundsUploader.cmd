@echo off
rem WOS2 RoundLog uploader: checks the save folder once a minute and sends new round files.
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File "%~dp0WOS2RoundsUploader.ps1"
