#!/bin/bash
# 重新签发工具箱调试 profile（改了 app.json5 的 bundleName 后必须执行）
# 用法：改下面的 NEW_BUNDLE，然后 bash resign.sh
set -e

JH="D:/Program Files/Huawei/DevEco Studio/jbr"
JAR="D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/lib/hap-sign-tool.jar"
LIB="D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/lib"
HERE="$(cd "$(dirname "$0")" && pwd)"

NEW_BUNDLE="com.positive2007.toolbox"

# 1. 从浏览器 profile 导出原始 JSON（含通用开发者证书 + system_core + ACL）
SRC_P7B="<YOUR_OHOS_CONFIG_DIR>/your-profile.p7b"
openssl cms -verify -noverify -inform DER -in "$SRC_P7B" 2>/dev/null > "$HERE/browser_profile.json"

# 2. 替换为新包名
sed "s/com.positive2007.browser/${NEW_BUNDLE}/" "$HERE/browser_profile.json" > "$HERE/profile.json"

# 3. 用 SDK 自带的 profile release CA 签发
"$JH/bin/java.exe" -jar "$JAR" sign-profile \
  -mode localSign \
  -keyAlias "openharmony application profile release" \
  -keyPwd 123456 \
  -profileCertFile "$LIB/OpenHarmonyProfileRelease.pem" \
  -inFile "$HERE/profile.json" \
  -signAlg SHA256withECDSA \
  -keystoreFile "$LIB/OpenHarmony.p12" \
  -keystorePwd 123456 \
  -outFile "$HERE/toolbox.p7b"

echo "OK: $HERE/toolbox.p7b (bundle-name=$NEW_BUNDLE)"
echo "注意：build-profile.json5 里 profile 字段要指向这个 p7b 的绝对路径"
