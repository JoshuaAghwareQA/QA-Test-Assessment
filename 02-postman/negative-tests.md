# Part B — Negative Tests (`POST /transfer`)

Environment: `ParaBank QA` (`https://parabank.parasoft.com/parabank/services/bank`)  
Header: `Accept: application/json`

| # | Test Case | Query Parameters Tested | Expected Result | Actual Result | Status | Response Time |
| :- | :--- | :--- | :--- | :--- | :--- | :--- |
| **N1** | Amount `0` | `fromAccountId={{fromAccountId}}&toAccountId={{toAccountId}}&amount=0` | Rejected with `4xx` (`400`/`422`); no transfer created | `200 OK` — Assertion failed: expected `200` to be one of `[400, 401, 403, 404, 422]` | **Bug (Fail)** | `< 3s` (Pass) |
| **N2** | Negative amount | `fromAccountId={{fromAccountId}}&toAccountId={{toAccountId}}&amount=-50` | Rejected with `4xx` (`400`/`422`); no balance change | `200 OK` — Assertion failed: expected `200` to be one of `[400, 401, 403, 404, 422]` | **Bug (Fail)** | `< 3s` (Pass) |
| **N3** | Non-numeric amount | `fromAccountId={{fromAccountId}}&toAccountId={{toAccountId}}&amount=abc` | Rejected with `4xx` (`400` Bad Request) | `404 Not Found` — Rejected invalid transfer | **Pass** *(note: `404` returned instead of `400`)* | `< 3s` (Pass) |
| **N4** | Non-existent account ID | `fromAccountId=999999999&toAccountId={{toAccountId}}&amount=10` | Rejected with `4xx` (`400`/`404`) | `400 Bad Request` — Rejected invalid transfer | **Pass** | `< 3s` (Pass) |
| **N5** | Amount larger than balance | `fromAccountId={{fromAccountId}}&toAccountId={{toAccountId}}&amount=999999999` | Rejected with `4xx` (`400`/`422`) for insufficient funds | `200 OK` — Assertion failed: expected `200` to be one of `[400, 401, 403, 404, 422]` | **Bug (Fail)** | `< 3s` (Pass) |
| **N6** | Missing parameter | `fromAccountId={{fromAccountId}}&amount=10` *(omitted `toAccountId`)* | Rejected with `4xx` (`400` Bad Request) | `400 Bad Request` — Rejected invalid transfer | **Pass** | `< 3s` (Pass) |

## Defect Summary
* **N1 (Zero Amount):** API accepts `amount=0` with `200 OK` instead of validating `amount > 0`.
* **N2 (Negative Amount):** API accepts `amount=-50` with `200 OK`, missing server-side lower-bound validation.
* **N5 (Overdraft / Insufficient Balance):** API accepts `amount=999999999` with `200 OK`, indicating no insufficient-funds guard on the transfer endpoint.
* **Minor Observation (N3):** Non-numeric `amount=abc` was properly rejected, though with `404 Not Found` rather than `400 Bad Request`.