# UNCOMMENT THESE LINES TO BUILD FROM LATEST COMMIT
# git reset --hard origin/main
# git pull

cd app

mise exec -- flutter clean
mise exec -- flutter pub get
mise exec -- flutter build windows

Compress-Archive -Path build/windows/x64/runner/Release/* -DestinationPath LocalSend-XXX-windows-x86-64.zip

cd ..

Write-Output 'Generated Windows zip!'