# UNCOMMENT THESE LINES TO BUILD FROM LATEST COMMIT
# git reset --hard origin/main
# git pull

cd app
mise exec -- flutter clean
mise exec -- flutter pub get
mise exec -- flutter precache --ios
(
	cd ios
	pod update
)
mise exec -- flutter build ipa
cd ..