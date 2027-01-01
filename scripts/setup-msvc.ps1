# Configure the existing Visual Studio installation on a hosted Windows runner.
# Keep the job's current directory. Export no unrelated shell state or secrets.
param([switch]$VerifyOnly)
$ErrorActionPreference = 'Stop'

if ($VerifyOnly) {
    # Run from the following step so this checks the persisted search path.
    foreach ($exe in 'cl.exe', 'link.exe') {
      $actual = (Get-Command $exe -CommandType Application | Select-Object -First 1).Source
      $intended = Join-Path $env:VCToolsInstallDir "bin\Hostx64\x64\$exe"
      if ($actual -ne $intended) { throw "Wrong compiler tool $actual" }
      Write-Host "Using $actual"
    }
    return
}

$locator = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$install = & $locator -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if ($LASTEXITCODE -ne 0 -or !$install) { throw 'Visual C++ x64 tools not found' }
& "$install\Common7\Tools\Launch-VsDevShell.ps1" -SkipAutomaticLocation -Arch amd64 -HostArch amd64
if (!$env:VCToolsInstallDir -or !$env:WindowsSdkDir -or !$env:INCLUDE -or !$env:LIB) {
    throw 'Visual Studio or the Windows SDK did not initialize'
}
$compiler = Join-Path $env:VCToolsInstallDir 'bin\Hostx64\x64'
$sdk = Join-Path $env:WindowsSdkVerBinPath 'x64'
foreach ($file in "$compiler\cl.exe", "$compiler\link.exe", "$sdk\rc.exe") {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing build tool $file" }
}
# The runner prepends each GITHUB_PATH entry. Keep MSVC ahead of Git's link.exe.
@($sdk, $compiler) | Out-File -FilePath $env:GITHUB_PATH -Append -Encoding utf8
foreach ($name in 'INCLUDE', 'LIB', 'LIBPATH', 'VCINSTALLDIR', 'VCToolsInstallDir',
         'VCToolsVersion', 'VSINSTALLDIR', 'VisualStudioVersion', 'WindowsSdkDir',
         'WindowsSDKVersion', 'WindowsSdkVerBinPath', 'UniversalCRTSdkDir', 'UCRTVersion',
         'VSCMD_ARG_HOST_ARCH', 'VSCMD_ARG_TGT_ARCH', 'VSCMD_VER') {
    $value = [Environment]::GetEnvironmentVariable($name)
    if ($value) { "$name=$value" | Out-File -FilePath $env:GITHUB_ENV -Append -Encoding utf8 }
}
