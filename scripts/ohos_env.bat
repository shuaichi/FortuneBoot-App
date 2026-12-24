@echo off
REM 【工程约束 / 防误报】G-M0-01 个人路径脱敏：优先读取环境变量 OHOS_SDK_WORKSPACE 与 DEVECO_STUDIO_HOME，零硬编码个人盘符路径。
REM Call from project root, or: call scripts\ohos_env.bat
REM Flutter SDK may expose bin\mingit -> PortableGit so DevEco FlutterTask can locate git.
if "%OHOS_SDK_WORKSPACE%"=="" (
    set "OHOS_SDK_WORKSPACE=%LOCALAPPDATA%\OpenHarmony\Workspace"
)
if "%DEVECO_STUDIO_HOME%"=="" (
    set "DEVECO_STUDIO_HOME=C:\Program Files\Huawei\DevEco Studio"
)
set "PATH=%DEVECO_STUDIO_HOME%\jbr\bin;%OHOS_SDK_WORKSPACE%\tools\PortableGit\cmd;%OHOS_SDK_WORKSPACE%\tools\PortableGit\bin;%DEVECO_STUDIO_HOME%\tools\hvigor\bin;%DEVECO_STUDIO_HOME%\tools\ohpm\bin;%DEVECO_STUDIO_HOME%\tools\node;%OHOS_SDK_WORKSPACE%\flutter_flutter\bin;%PATH%"
set "JAVA_HOME=%DEVECO_STUDIO_HOME%\jbr"
set "DEVECO_SDK_HOME=%DEVECO_STUDIO_HOME%\sdk"
set "PUB_CACHE=%OHOS_SDK_WORKSPACE%\pub-cache"
set "FLUTTER_ROOT=%OHOS_SDK_WORKSPACE%\flutter_flutter"
echo [ohos_env] OHOS_SDK_WORKSPACE=%OHOS_SDK_WORKSPACE%
echo [ohos_env] DEVECO_STUDIO_HOME=%DEVECO_STUDIO_HOME%
echo [ohos_env] FLUTTER_ROOT=%FLUTTER_ROOT%
echo [ohos_env] JAVA_HOME=%JAVA_HOME%
echo [ohos_env] DEVECO_SDK_HOME=%DEVECO_SDK_HOME%
echo [ohos_env] PUB_CACHE=%PUB_CACHE%
