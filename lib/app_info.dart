/// Shown in Settings. Release builds pass the version of their git tag; this default is for
/// other builds. Keep it in step with `version` in pubspec.yaml (a test checks this).
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');
