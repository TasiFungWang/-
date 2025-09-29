@echo off
setlocal

REM [Receiver] Step 1: Key generation (only run once)
mkdir RRR 2>nul
mkdir KEYS 2>nul
echo [Receiver] Generating key pair...
if not exist .\RRR\receiver.pri (
    openssl genpkey -algorithm RSA -out .\RRR\receiver.pri -pkeyopt rsa_keygen_bits:2048
    openssl rsa -in .\RRR\receiver.pri -pubout -out .\RRR\receiver.pub
    copy /Y .\RRR\receiver.pub .\KEYS\receiver.pub >nul
)

:waitdata
echo.
echo.
echo wait data
if exist .\KEYS\message.enc if exist .\KEYS\aes.enc (
    copy /Y .\KEYS\message.enc .\RRR\message.enc >nul
    copy /Y .\KEYS\aes.enc .\RRR\aes.enc >nul
    echo Received information
    goto decrypt
)
timeout /t 2 >nul
goto waitdata

:decrypt
echo.
echo.
echo [Receiver] Decrypting AES key...
openssl pkeyutl -decrypt -inkey .\RRR\receiver.pri -in .\RRR\aes.enc -out .\RRR\aes.key
type .\RRR\aes.key

echo [Receiver] Decrypting message...
openssl enc -d -aes-128-cbc -in .\RRR\message.enc -out .\RRR\message.txt -pass file:.\RRR\aes.key
type .\RRR\message.txt

echo The information has indeed been received. Please start signing and confirming. > .\KEYS\received.ok

:waitsig
echo.
echo.
echo wait signature
if exist .\KEYS\signature.rsa (
    copy /Y .\KEYS\signature.rsa .\RRR\signature.rsa >nul
    openssl dgst -sha256 -verify .\KEYS\sender.pub -signature .\RRR\signature.rsa .\RRR\message.txt
    echo [Receiver] Signing reply...
    openssl dgst -sha256 -sign .\RRR\receiver.pri -out .\RRR\signature_back.rsa .\RRR\message.txt
    type .\RRR\signature_back.rsa
    copy /Y .\RRR\signature_back.rsa .\KEYS\signature_back.rsa >nul
    echo The digital signature has been sent to the sender
	goto waitsuc
)
timeout /t 2 >nul
goto waitsig

:waitsuc
echo.
echo.
echo wait success
if exist .\KEYS\final.ok (
    type .\KEYS\final.ok
    pause
    exit /b
)
timeout /t 2 >nul
goto waitsuc
