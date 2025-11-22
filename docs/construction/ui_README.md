# Sunkei UI — README

このファイルは `app/` に作成した Flutter UI スキャフォールドのセットアップと実行手順をまとめたものです。

## 前提（macOS, zsh）
- Git がインストールされていること
- Homebrew（推奨）: https://brew.sh/
- Xcode（iOS 向けビルド時）
- Android Studio（Android 向けビルド時）

※ 以前の実行ログでは `flutter` コマンドが見つからず (`exit code 127`) ました。以下に macOS 上での Flutter セットアップ手順を示します。

---

## 1) Flutter SDK のインストール（推奨: Git から）

ターミナルで次を実行します（`~/development` は任意のインストール先に置き換えてください）:

```bash
mkdir -p ~/development
git clone https://github.com/flutter/flutter.git -b stable ~/development/flutter
```

パスを通す（`~/.zshrc` を利用している場合）:

```bash
echo 'export PATH="$PATH:$HOME/development/flutter/bin"' >> ~/.zshrc
source ~/.zshrc
```

インストール確認:

```bash
flutter --version
flutter doctor
```

## 2) iOS 用の準備（macOS のみ）

- Xcode を App Store からインストール。
- ライセンスの同意と初期化:

```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
```
- CocoaPods（iOS ランタイムの依存管理）:

```bash
brew install cocoapods
# または
sudo gem install cocoapods
```

もし CocoaPods 関連でエラーが出る場合:

```bash
cd ios
pod install
```

## 3) Android 用の準備

- Android Studio をインストールし、SDK とコマンドラインツールをセットアップしてください。
- `~/.zshrc` に SDK パスを追加（パスは環境により異なる場合があります）:

```bash
echo 'export ANDROID_SDK_ROOT="$HOME/Library/Android/sdk"' >> ~/.zshrc
echo 'export PATH="$PATH:$ANDROID_SDK_ROOT/emulator:$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin"' >> ~/.zshrc
source ~/.zshrc
```

ライセンス同意:

```bash
flutter doctor --android-licenses
```

## 4) リポジトリ内の Flutter アプリを動かす

```bash
cd /Users/m-machida/products/sunkei/app
flutter pub get
flutter run
```

エミュレーター/シミュレーターを使う場合は、先に起動しておくか `flutter emulators`/`open -a Simulator` 等で起動してください。

## 5) テスト実行

```bash
cd /Users/m-machida/products/sunkei/app
flutter test
```

特定のテストファイルだけ実行する場合:

```bash
flutter test test/run_timer_screen_test.dart
```

## 6) トラブルシューティング
- `flutter` が見つからない（`zsh: command not found: flutter`）場合: PATH が正しく設定されているか `echo $PATH` で確認してください。
- CocoaPods の実行で権限エラーが出る場合は `sudo gem install cocoapods` や `brew install cocoapods` を試してください。
- iOS のビルドでエラーが出たら、Xcode を開いて一度ビルドしてみると依存が解決されることがあります。

---

問題が発生したら、発生したエラーメッセージを教えてください。環境依存の問題は一緒に解決します。
