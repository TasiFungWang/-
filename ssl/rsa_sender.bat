@echo off
setlocal

REM [Sender] Step 1: Key generation (only run once)
mkdir TTT 2>nul
mkdir KEYS 2>nul
echo [Sender] Generating key pair...
if not exist .\TTT\sender.pri (
    openssl genpkey -algorithm RSA -out .\TTT\sender.pri -pkeyopt rsa_keygen_bits:2048
    openssl rsa -in .\TTT\sender.pri -pubout -out .\TTT\sender.pub
    copy /Y .\TTT\sender.pub .\KEYS\sender.pub >nul
)

REM [Sender] Step 2: Input message to send
echo.
set /p msgfile="Enter file path to send: "
copy /Y %msgfile% .\TTT\message.txt >nul

REM [Sender] Generate symmetric AES key (16 bytes)
echo.
echo [Sender] Generating symmetric key...
openssl rand -hex 16 > .\TTT\aes.key
type .\TTT\aes.key

REM Encrypt message with symmetric key
echo.
echo.
echo [Sender] Encrypting message with AES key...
openssl enc -aes-128-cbc -salt -in .\TTT\message.txt -out .\TTT\message.enc -pass file:.\TTT\aes.key
type .\TTT\message.enc

REM Encrypt AES key with receiver public key
echo.
echo.
echo [Sender] Encrypting AES key with receiver's public key...
openssl pkeyutl -encrypt -pubin -inkey .\KEYS\receiver.pub -in .\TTT\aes.key -out .\TTT\aes.enc
type .\TTT\aes.enc

echo [Sender] Sending files...
copy /Y .\TTT\message.enc .\KEYS\message.enc >nul
copy /Y .\TTT\aes.enc .\KEYS\aes.enc >nul
echo Data has been sent to the recipient, waiting for reply...

:waitrecv
echo.
echo.
echo wait recive
if exist .\KEYS\received.ok (
    del .\KEYS\received.ok
    goto sign_message
)
timeout /t 2 >nul
goto waitrecv

:sign_message
echo.
echo.
echo signature message
echo [Sender] Signing message...
openssl dgst -sha256 -sign .\TTT\sender.pri -out .\TTT\signature.rsa .\TTT\message.txt
type .\TTT\signature.rsa
copy /Y .\TTT\signature.rsa .\KEYS\signature.rsa >nul
echo The information has been sent to the recipient, waiting for signature...

:waitsigback
echo.
echo.
echo wait signature back
if exist .\KEYS\signature_back.rsa (
    openssl dgst -sha256 -verify .\KEYS\receiver.pub -signature .\KEYS\signature_back.rsa .\TTT\message.txt
    echo All steps have been verified without any problems > .\KEYS\final.ok
    echo All steps have been verified without any problems
    pause
    exit /b
)
timeout /t 2 >nul
goto waitsigback
