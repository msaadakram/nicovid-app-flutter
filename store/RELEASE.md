# NicoVid 1.1.0 (release artifacts)

Signed with the `upload` key from `android/upload-keystore.jks`
(CN=SoftTex Solutions, OU=Engineering, O=SoftTex Solutions, C=PK).

| ABI | File | Size |
|---|---|---|
| arm64-v8a (primary) | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | ~62 MB |
| armeabi-v7a | `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` | ~95 MB |
| x86_64 | `build/app/outputs/flutter-apk/app-x86_64-release.apk` | ~70 MB |

Build:

```bash
flutter build apk --release --split-per-abi \
  --obfuscate --split-debug-info=build/symbols
```

Public download links are shared with the project owner on Pixeldrain; the
keystore and its password are stored outside of Git (see the handover note).
