Running tests (root)

Prerequisites: Install Dart SDK (>=2.17). On macOS you can use Homebrew: `brew install dart`.

Run from repository root:

```bash
dart pub get
dart test
```

This will run the unit tests under `test/` (TimerLogic and RetryPolicy). There's also a sample package under `test_samples_dart/` — to run its tests:

```bash
cd test_samples_dart
dart pub get
dart test
```
