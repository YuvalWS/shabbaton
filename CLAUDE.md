# Rules for this repo

- Layout: every row of the Shabbat face must fit the round screen with its longest text.
  `source/kodesh/KodeshLayoutTests.mc` checks this. When you add or change a row, a setting value,
  a string, a font or a device, extend those tests to cover the new longest values.
- Run `.\tools\ciq.ps1 test-all` (all watches in manifest.xml) before every store upload; it must
  report "ALL n DEVICES PASSED". Screenshots (`tools/docker/shot.sh`) are for looking, not a substitute.
- Shell scripts under `tools/docker/` must keep LF line endings.
- Never commit `developer_key*`, `bin/`, `screenshots/`, `tools/debug-source/` or `tools/personal/`.
