@echo off
rem Them du lieu mau vao database trong .env roi thoat. Can SEED_PASSWORD trong .env.
cd /d "%~dp0"
call mvnw.cmd -q spring-boot:run "-Dspring-boot.run.arguments=--seed-demo-data"
