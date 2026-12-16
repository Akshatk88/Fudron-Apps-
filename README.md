# Fudron Apps

Flutter apps for the Fudron food delivery platform.

| App | Folder | Package |
|---|---|---|
| Customer | `fudron_user` | `com.user.fudron` |
| Restaurant | `fudron_restaurant` | `com.vendor.fudron` |
| Delivery partner | `fudron_delivery` | `com.delivery.fudron` |

## Run

```sh
cd fudron_user
flutter pub get
flutter run
```

Each app is independent; use the same commands in the other folders.

## Release build

Signing files are not part of the repository. Add `android/key.properties` with
`storeFile`, `storePassword`, `keyAlias` and `keyPassword`, place the keystore in
`android/`, then run:

```sh
flutter build appbundle --release
```
