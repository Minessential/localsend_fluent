# UNCOMMENT THESE LINES TO BUILD FROM LATEST COMMIT
# git reset --hard origin/main
# git pull

cd app
mise exec -- flutter clean
mise exec -- flutter pub get
mise exec -- flutter build appbundle
cd ..

Write-Output 'Generated Android Appbundle!'