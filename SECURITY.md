# Security

Rustkey reads every key you type, so a flaw in it matters. Please report one privately, not in a public issue.

## Reporting a vulnerability

Use GitHub's private reporting: open the repository's [Security tab](https://github.com/bigin-guild/rustkey/security) and choose **Report a vulnerability**. Only the maintainers see the report. Include the Rustkey version (Settings → About), your macOS version, and the steps that show the problem.

We aim to acknowledge a report within a week, and we credit reporters in the release notes unless you ask us not to.

## Supported versions

Only the latest release gets security fixes. `brew update && brew upgrade --cask rustkey`, or Settings → General → Check for Updates, tells you whether you have it.

## What Rustkey does with your keys

Rustkey handles keys on your Mac only. It sends nothing over the network, except the update check you start yourself from Settings → General. It stops reading keys while macOS Secure Input is on, for example in password fields. The "Privacy" section of the README has the details.
