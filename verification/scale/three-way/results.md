# Three-way Native replay

Windows-11-10.0.26300-SP0 · AMD64 · 1,000,000 rows · 12 trials per build per dataset

Every build runs first, second and third four times each. Times are median sort ms. Ratios divide each reference median by the checkout median. Parentheses count the rounds in which the checkout was faster, using the same three-process round.

| Input | 0.6.0 | 584030b | Checkout | vs 0.6.0 | vs 584030b |
| --- | ---: | ---: | ---: | ---: | ---: |
| many-copies | 229.78 | 299.50 | 136.40 | 1.68× (12/12) | 2.20× (12/12) |
| mixed-tails | 929.37 | 278.60 | 148.75 | 6.25× (12/12) | 1.87× (12/12) |
| diverse | 201.33 | 209.33 | 89.52 | 2.25× (12/12) | 2.34× (12/12) |
| captions | 220.31 | 220.84 | 134.36 | 1.64× (12/12) | 1.64× (12/12) |
| nested | 325.54 | 335.29 | 216.65 | 1.50× (12/12) | 1.55× (11/12) |
| rare-tails | 225.72 | 131.28 | 77.92 | 2.90× (12/12) | 1.68× (11/12) |
| sparse | 359.18 | 355.45 | 306.33 | 1.17× (12/12) | 1.16× (12/12) |

Median process peak through the sort barrier, including input and runtime, in MiB.

| Input | 0.6.0 | 584030b | Checkout |
| --- | ---: | ---: | ---: |
| many-copies | 75.82 | 75.83 | 75.83 |
| mixed-tails | 79.88 | 69.57 | 69.57 |
| diverse | 68.20 | 68.21 | 68.21 |
| captions | 80.42 | 80.44 | 80.47 |
| nested | 129.36 | 129.37 | 129.37 |
| rare-tails | 68.45 | 68.89 | 68.89 |
| sparse | 94.30 | 94.31 | 94.30 |
