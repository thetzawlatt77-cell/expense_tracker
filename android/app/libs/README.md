# Amazon Appstore SDK Integration

This directory contains the Amazon Appstore SDK files for DRM integration.

## Required Files

### 1. Download Amazon Appstore SDK
- Go to [Amazon Developer Portal](https://developer.amazon.com/)
- Navigate to "Appstore SDK" section
- Download the latest Android SDK (usually a .zip file)
- Extract the SDK files

### 2. Required JAR/AAR Files
Place the following files in this directory:

```
android/libs/
├── README.md (this file)
├── AmazonAppstoreSDK.jar (or .aar)
├── AmazonDRM.jar (or .aar)
└── (other Amazon SDK dependencies)
```

### 3. Common Amazon SDK Files
- `AmazonAppstoreSDK.jar` - Main Appstore SDK
- `AmazonDRM.jar` - DRM functionality
- `AmazonInAppPurchasing.jar` - In-app purchasing (if needed)
- `AmazonDeviceMessaging.jar` - Device messaging (if needed)

## Integration Steps

### 1. Add JAR files to build.gradle
Add the following to `android/app/build.gradle.kts`:

```kotlin
dependencies {
    // Amazon SDK files
    implementation files('libs/AmazonAppstoreSDK.jar')
    implementation files('libs/AmazonDRM.jar')
    // Add other Amazon SDK files as needed
}
```

### 2. Add ProGuard Rules
Add ProGuard rules to `android/app/proguard-rules.pro`:

```proguard
# Amazon SDK
-keep class com.amazon.** { *; }
-dontwarn com.amazon.**
```

### 3. Update AndroidManifest.xml
Ensure the following permissions are added (already done):

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
```

## Important Notes

1. **SDK Version**: Use the latest version of Amazon Appstore SDK
2. **Compatibility**: Ensure SDK is compatible with your target Android API level
3. **Dependencies**: Some Amazon SDK files may have additional dependencies
4. **Testing**: Test thoroughly on Amazon Appstore installations

## Troubleshooting

- If you get "Class not found" errors, ensure all JAR files are properly added
- Check that ProGuard rules are correctly configured
- Verify that Amazon Appstore is installed on test devices
- Ensure authentication key is properly placed in assets

## Documentation

- [Amazon Appstore SDK Documentation](https://developer.amazon.com/docs/in-app-purchasing/drm-android.html)
- [DRM Sample App](https://developer.amazon.com/docs/in-app-purchasing/drm-sample-app.html)
- [Amazon Developer Console](https://developer.amazon.com/)
