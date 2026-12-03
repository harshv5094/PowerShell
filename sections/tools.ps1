# Scoop Options
if (Get-Command scoop -ErrorAction SilentlyContinue)
{
  Import-Module scoop-completion

  # Setting up scoop search
  . ([ScriptBlock]::Create((& scoop-search --hook | Out-String)))
}

# Robbyrussel-style prompt (replaces starship)
# Reads .git/HEAD directly instead of spawning git on every prompt
# (~99 ms -> a few ms). Handles worktrees and detached HEAD.
$global:__gitCache = @{ Path = $null; Stamp = $null; Branch = $null }

function Get-GitBranchFast
{
  $dir = $PWD.ProviderPath
  while ($dir)
  {
    $gitPath = Join-Path $dir '.git'
    if (Test-Path -LiteralPath $gitPath)
    {
      $headPath = if (Test-Path -LiteralPath $gitPath -PathType Leaf)
      {
        # Worktree/submodule: .git is a file containing "gitdir: <path>"
        $relative = ((Get-Content -LiteralPath $gitPath -TotalCount 1) -replace '^gitdir:\s*', '').Trim()
        if ([IO.Path]::IsPathRooted($relative)) { $relative } else { Join-Path $dir $relative }
      }
      else
      {
        Join-Path $gitPath 'HEAD'
      }

      if (-not (Test-Path -LiteralPath $headPath)) { return $null }

      $item = Get-Item -LiteralPath $headPath -Force
      if ($global:__gitCache.Path -eq $item.FullName -and $global:__gitCache.Stamp -eq $item.LastWriteTimeUtc)
      {
        return $global:__gitCache.Branch
      }

      $line = [IO.File]::ReadAllText($item.FullName).Trim()
      $branch = if ($line -like 'ref: refs/heads/*')
      {
        $line.Substring(16)
      }
      else
      {
        # Detached HEAD: use the short commit hash
        $line.Substring(0, [Math]::Min(7, $line.Length))
      }

      $global:__gitCache.Path = $item.FullName
      $global:__gitCache.Stamp = $item.LastWriteTimeUtc
      $global:__gitCache.Branch = $branch
      return $branch
    }

    $parent = Split-Path -Parent $dir
    if ($parent -eq $dir) { break }
    $dir = $parent
  }

  return $null
}

function prompt
{
  $branch = Get-GitBranchFast

  $prompt = "➜ $(Split-Path -Leaf (Get-Location)) "
  if ($branch)
  {
    $prompt += "git:($branch) "
  }

  return $prompt
}

# FZF options
if (Get-Command fzf -ErrorAction SilentlyContinue)
{
  $env:FZF_DEFAULT_OPTS = "--reverse --border --bind 'alt-j:down,alt-k:up'"
}

# Zoxide initialization
if (Get-Command zoxide -ErrorAction SilentlyContinue)
{
  Invoke-Expression (& { (zoxide init --cmd cd powershell | Out-String) })
}
