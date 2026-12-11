# weidegrund-install

Installs Weidegrund on Windows, or updates an installation that is
already there. In PowerShell:

```powershell
irm https://raw.githubusercontent.com/JustusW/weidegrund-install/main/install.ps1 | iex
```

It installs Git and the GitHub CLI with winget if they are missing, signs
you in to GitHub, clones the private repository `JustusW/weidegrund` -
your account needs access to it - and runs the installer that repository
carries. Run it again to update.

To install somewhere other than `~\Weidegrund`:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/JustusW/weidegrund-install/main/install.ps1))) -Path D:\Weidegrund
```
