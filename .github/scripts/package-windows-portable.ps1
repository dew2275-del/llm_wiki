param(
  [Parameter(Mandatory = $true)]
  [string]$Version
)

$ErrorActionPreference = "Stop"

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "../..")
$ExePath = Join-Path $RepoRoot "src-tauri/target/release/llm-wiki.exe"
$PdfiumPath = Join-Path $RepoRoot "src-tauri/pdfium/pdfium.dll"
$McpRoot = Join-Path $RepoRoot "mcp-server"
$DistRoot = Join-Path $RepoRoot "dist-portable"
$PortableName = "LLM-Wiki-$Version-ko-unofficial-windows-x64-portable"
$PortableRoot = Join-Path $DistRoot $PortableName
$ZipPath = Join-Path $DistRoot "$PortableName.zip"
$PortableExeName = "LLM Wiki Korean Unofficial.exe"

if (!(Test-Path $ExePath)) {
  throw "Tauri executable was not found at $ExePath"
}
if (!(Test-Path $PdfiumPath)) {
  throw "PDFium DLL was not found at $PdfiumPath"
}
foreach ($Path in @(
  (Join-Path $McpRoot "package.json"),
  (Join-Path $McpRoot "dist"),
  (Join-Path $McpRoot "node_modules")
)) {
  if (!(Test-Path $Path)) {
    throw "Required MCP resource was not found at $Path. Run npm --prefix mcp-server ci and npm run mcp:build first."
  }
}

if (Test-Path $PortableRoot) {
  Remove-Item -Recurse -Force $PortableRoot
}
if (Test-Path $ZipPath) {
  Remove-Item -Force $ZipPath
}
New-Item -ItemType Directory -Force $PortableRoot | Out-Null

Copy-Item $ExePath (Join-Path $PortableRoot $PortableExeName)

New-Item -ItemType Directory -Force (Join-Path $PortableRoot "pdfium") | Out-Null
Copy-Item $PdfiumPath (Join-Path $PortableRoot "pdfium/pdfium.dll")

$PortableMcpRoot = Join-Path $PortableRoot "mcp-server"
New-Item -ItemType Directory -Force $PortableMcpRoot | Out-Null
Copy-Item (Join-Path $McpRoot "package.json") (Join-Path $PortableMcpRoot "package.json")
Copy-Item -Recurse (Join-Path $McpRoot "dist") (Join-Path $PortableMcpRoot "dist")
Copy-Item -Recurse (Join-Path $McpRoot "node_modules") (Join-Path $PortableMcpRoot "node_modules")
Copy-Item (Join-Path $RepoRoot "LICENSE") (Join-Path $PortableRoot "LICENSE")

$SourceUrl = if ($env:GITHUB_SERVER_URL -and $env:GITHUB_REPOSITORY -and $env:GITHUB_SHA) {
  "$($env:GITHUB_SERVER_URL)/$($env:GITHUB_REPOSITORY)/commit/$($env:GITHUB_SHA)"
} else {
  "See the source repository and commit used to produce this archive."
}

@"
LLM Wiki Korean Unofficial Windows Portable

Run "$PortableExeName" from this folder. Keep the pdfium/ and mcp-server/ folders next to the executable.

This is an unofficial Korean build and is not distributed by the upstream LLM Wiki project.
It does not install start-menu shortcuts or auto-update hooks.
Its app identifier is separate from the official build, so application settings are stored separately.
Do not run the official and unofficial builds at the same time: the API port and selected Wiki folder are not isolated.
"@ | Set-Content -Encoding UTF8 (Join-Path $PortableRoot "README-portable.txt")

@"
LLM Wiki $Version Unofficial Korean Build

Source commit:
$SourceUrl

Translation attribution:
The initial 710 Korean translations were authored by moduvoice
<moduvoicr77@gmail.com> in upstream PR #550, commit
f1df98e406208afa957da516b9919743530e0fb6.
The original author and source trailer are preserved in this repository.

License:
GNU General Public License v3.0 (GPLv3). The complete license is included
as LICENSE in this archive.

Important:
This is an unofficial, unsigned build. Windows Smart App Control may block it.
Do not run it at the same time as the official build because the API port and
selected Wiki folder are not isolated.
"@ | Set-Content -Encoding UTF8 (Join-Path $PortableRoot "README-KO.txt")

Compress-Archive -Path (Join-Path $PortableRoot "*") -DestinationPath $ZipPath -CompressionLevel Optimal
Write-Host "Created $ZipPath"
