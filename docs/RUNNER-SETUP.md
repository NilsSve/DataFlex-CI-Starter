# Setting up the build machine (a self-hosted runner)

GitHub runs the workflow on a **runner**: a machine with GitHub's runner program on it, which waits for work. GitHub's
own runners have no DataFlex, and DataFlex is installed and activated, not downloaded for each run. So the builds run
on a machine of yours: a **self-hosted runner**.

## 1. The machine

- **Windows 10 or 11, or Windows Server**, with **DataFlex 26** installed and activated, and **git**.
- **Use a separate machine or a virtual machine, not your own development PC.** The runner runs whatever the
  workflow says, with the rights of the account it runs under. A virtual machine you can reset from a snapshot is
  ideal.
- **The DataFlex licence:** check with Data Access what your licence allows for a machine that only builds and tests.

## 2. Install the runner

1. On GitHub, open your repository, then **Settings → Actions → Runners → New self-hosted runner**, and pick
   **Windows**.
2. GitHub shows a short list of PowerShell commands: download, unpack, and `config.cmd` with a one-time token. Run
   them on the build machine, in a folder such as `C:\actions-runner`.
3. When `config.cmd` asks:
   - **Labels:** add `dataflex`. The runner already has `self-hosted` and `windows`, and the workflow asks for all
     three, so it never lands on a machine without DataFlex.
   - **Run as a service:** answer **Y**, so the runner starts with Windows. Choose an ordinary user account with no
     administrator rights.
4. The runner now shows as **Idle** under **Settings → Actions → Runners**.

For an organisation with several repositories, add the runner at the organisation level instead (**Organisation
settings → Actions → Runners**), and every repository can use it.

## 3. Check it

- Push a commit, or open **Actions → DataFlex CI → Run workflow**. The run should be green within a few minutes.
- If df-cli is not at `C:\Program Files\DataFlex 26.0\Bin\df-cli.exe`, change `DF_CLI` at the top of the workflow.

## 4. Public repositories and pull requests

On a **public** repository anyone can open a pull request, and a workflow runs that pull request's code on your
runner. So:

- Under **Settings → Actions → General → Fork pull request workflows from outside collaborators**, choose
  **Require approval for all outside collaborators**. A run from someone outside then waits until you have read the
  change and pressed **Approve and run**.
- Keep the runner machine free of anything you would not want a stranger's code to read: no other source, no
  passwords, no real customer data.

GitHub's own advice is to use self-hosted runners with private repositories. On a public one, approve each outside
run yourself.

## When a run hangs or fails without a reason

- **"The tests did not finish within N minutes"**: a DataFlex program is waiting on an error box. A runner that runs
  as a service has no screen, so nobody sees the box. Run `.\ci\Test.ps1` on your own PC to see it.
- **"without writing test-results.xml"**: the test program stopped at startup, often on a missing `Config.ws`,
  filelist or table. A fresh clone has only what is in git.
- **"df-cli was not found"**: DataFlex is missing on the runner, or it is installed somewhere else (see `DF_CLI`).
