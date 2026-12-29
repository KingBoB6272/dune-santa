# Publishes Dirty Santa on Arrakis to GitHub Pages (no git needed, only the GitHub CLI "gh").
# Usage, from the dune-santa folder:   powershell -ExecutionPolicy Bypass -File scripts\deploy-pages.ps1
# It checks the script in index.html for syntax errors, then replaces the repo's main branch with these files in one commit.
param(
  [string]$Repo = 'KingBoB6272/dune-santa',
  [string]$Message = "Publish Dirty Santa $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
# Only these files are public. Add new ones here on purpose.
$files = 'index.html', 'manifest.json', 'icons/icon-192.png', 'icons/icon-512.png', 'tv/index.html', 'README.md', 'scripts/deploy-pages.ps1'

$check = Join-Path ([IO.Path]::GetTempPath()) "dune-santa-check-$PID.js"
$body = Join-Path ([IO.Path]::GetTempPath()) "dune-santa-deploy-$PID.json"
function Invoke-Gh([string]$method, [string]$path, $data) {
  [IO.File]::WriteAllText($body, ($data | ConvertTo-Json -Depth 6 -Compress), (New-Object Text.UTF8Encoding $false))
  $out = gh api -X $method $path --input $body
  if ($LASTEXITCODE -ne 0) { throw "gh api $method $path failed" }
  return $out | ConvertFrom-Json
}

try {
  $html = [IO.File]::ReadAllText((Join-Path $root 'index.html'))
  [IO.File]::WriteAllText($check, [regex]::Match($html, '(?s)<script>(.*)</script>').Groups[1].Value)
  node --check $check
  if ($LASTEXITCODE -ne 0) { throw 'index.html has a syntax error, so nothing was published' }

  # The repo is public, so commits use GitHub's no-reply address, not the account's real email.
  $me = gh api user | ConvertFrom-Json
  $author = @{ name = $me.login; email = "$($me.id)+$($me.login)@users.noreply.github.com" }

  $tree = @()
  foreach ($rel in $files) {
    $blob = Invoke-Gh 'POST' "repos/$Repo/git/blobs" @{ content = [Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $root $rel))); encoding = 'base64' }
    $tree += @{ path = $rel; mode = '100644'; type = 'blob'; sha = $blob.sha }
    Write-Host "uploaded $rel"
  }
  # Tells GitHub Pages to serve the files as they are.
  $empty = Invoke-Gh 'POST' "repos/$Repo/git/blobs" @{ content = ''; encoding = 'utf-8' }
  $tree += @{ path = '.nojekyll'; mode = '100644'; type = 'blob'; sha = $empty.sha }

  $head = gh api "repos/$Repo/git/ref/heads/main" | ConvertFrom-Json
  if ($LASTEXITCODE -ne 0) { throw "Could not read the main branch of $Repo" }
  $newTree = Invoke-Gh 'POST' "repos/$Repo/git/trees" @{ tree = $tree }
  $commit = Invoke-Gh 'POST' "repos/$Repo/git/commits" @{ message = $Message; tree = $newTree.sha; parents = @($head.object.sha); author = $author; committer = $author }
  Invoke-Gh 'PATCH' "repos/$Repo/git/refs/heads/main" @{ sha = $commit.sha } | Out-Null
} finally {
  foreach ($f in $check, $body) { if (Test-Path $f) { Remove-Item $f } }
}
$owner, $name = $Repo.Split('/')
Write-Host "Published. Live in a minute or two at https://$($owner.ToLower()).github.io/$name/"
