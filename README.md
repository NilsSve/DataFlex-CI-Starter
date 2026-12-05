# DataFlex CI Starter

A GitHub template for **continuous integration (CI) of a DataFlex 26 workspace**: every push and every pull request
is built with `df-cli` and its DFUnit tests are run, and GitHub shows a green tick or a red cross next to the commit.

It is a working example, green from the start. Copy it, then replace the sample code with your own.

## What it does

On every push and pull request, the workflow in [.github/workflows/dataflex-ci.yml](.github/workflows/dataflex-ci.yml):

1. **Builds the workspace** with `df-cli build` ([ci/Build.ps1](ci/Build.ps1)). A compiler error fails the run, and the
   compiler's own error lines are shown on the run's page.
2. **Runs the unit tests** unattended with DFUnit's `-c -o test-results.xml` ([ci/Test.ps1](ci/Test.ps1)). A failed
   test fails the run, with the test's name and "Should have been [x] but was [y]" on the run's summary page.
3. **Stops a test run that hangs.** A DataFlex program that shows an error box waits for someone to click OK, and on
   a build server nobody ever does. After a time limit (10 minutes by default) the program is stopped and the run
   fails with a message saying so, instead of hanging for hours.
4. **Keeps `test-results.xml`** (JUnit XML) with the run, to download.

Both scripts run the same way on your own PC, so "it fails on the build server" can always be repeated at your desk:

```powershell
.\ci\Build.ps1
.\ci\Test.ps1
```

## What is in here

| Path | What it is |
|---|---|
| `DataFlexCIStarter.sws` | A DataFlex 26 workspace with one dependency, the [DFUnit](https://github.com/NilsSve/Library-DFUnit) package. `df-cli` fetches it on the first build. |
| `AppSrc\PriceFunctions.pkg` | Sample code: two small price functions. Replace it with your own. |
| `AppSrc\oPriceFunctions-Tests.pkg` | Their tests. |
| `AppSrc\UnitTests.src`, `UnitTests.cfg`, `oUnit_Tests.pkg`, `oExample-Tests.pkg` | The DFUnit test program and its root fixture, as DFUnit's `SetupUnitTests.ps1` writes them. |
| `Data\filelist.cfg` | An empty filelist. A DataFlex program will not start without one; see below. |
| `Programs\Config.ws` | The workspace paths the programs read at startup. Keep it in git. |
| `ci\Build.ps1`, `ci\Test.ps1` | The build and test steps. |
| `docs\RUNNER-SETUP.md` | How to set up the machine that runs the builds. |

## Getting started

1. **Make your own copy:** on GitHub, press **Use this template**, or copy the files into your own repository.
2. **Set up a runner.** GitHub's own build machines don't have DataFlex, so the builds run on a machine of yours with
   DataFlex 26 installed. [docs/RUNNER-SETUP.md](docs/RUNNER-SETUP.md) takes you through it, step by step.
3. **Push.** The **Actions** tab shows the run. The first build takes a little longer, while `df-cli` fetches DFUnit.
4. **Try a red run:** change an expected value in `oPriceFunctions-Tests.pkg`, push, and watch the run fail and name
   the test.

## Using it for your own workspace

- Copy `.github\workflows\dataflex-ci.yml` and the `ci` folder into your repository.
- No test program yet? Install DFUnit (add it to the `.sws` dependencies, as in `DataFlexCIStarter.sws`), and run
  `SetupUnitTests.ps1`, which DFUnit puts in the workspace root. It copies the test program into your AppSrc and adds
  it to the workspace's projects.
- Check the `env:` values at the top of the workflow: `TOOLCHAIN` and `TEST_PROGRAM` differ for 32-bit programs
  (`26.0.0+windows-32` and `Programs\UnitTests.exe`).
- Everything a program needs at startup must be in git. A fresh clone on the runner has only what is committed:
  `Programs\Config.ws`, the filelist, and any table the tests open. Tests that need data should create it, or copy
  it from a committed test folder into a temporary one.

## Things that bite

- **"The Workspace file does not have a path defined for the FileList" (error 4415).** The program's `Config.ws` has
  no `FileList=` line, because the Data folder had no `filelist.cfg` when it was generated. Commit a `filelist.cfg`,
  even an empty one, and run `df-cli config <workspace>.sws` once.
- **`Round()` answers an Integer.** `(Round(nValue * 100) / 100)` drops the decimals. Move the rounded value into a
  Number variable first. The sample's tests caught this one while it was being written.
- **A run that hangs** is nearly always an error box. Run `.\ci\Test.ps1` on your own PC to see it.

## Going further

- [DFRefactor](https://github.com/NilsSve/DFRefactor)'s command-line export writes a CI sample that adds a code scan
  of the whole workspace to these steps, with its findings shown in GitHub's code-scanning view.
- `df-cli` itself: Data Access's documentation on building from the command line.

## License

MIT. See [LICENSE](LICENSE).
