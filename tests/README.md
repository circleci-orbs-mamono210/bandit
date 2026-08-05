# Test fixtures

Fixtures used by `.circleci/test-deploy.yml`. black exits 0 when it finds no
Python files, so the tests need real sources to be meaningful.

- `clean/formatted.py` is formatted under black's defaults, so the default
  parameters must exit 0 on it. It stops being clean at `line-length: 40`,
  which is what the `line-length` test relies on. Keep it that way when
  editing the fixture.
- `unformatted/spacing.py` has whitespace black always rewrites, regardless of
  the string and comma options. It backs the diff, `output-file` and
  `exit-zero` tests, and the write-mode test rewrites it.
- `unformatted/quotes.py` differs from black's style only in string quoting,
  so it must fail with the defaults and pass with
  `skip-string-normalization: true`. Do not introduce any other formatting
  difference in it.
