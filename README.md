# QA Engineer Take-Home Assessment

This repository contains my completed deliverables for the QA Engineer take-home assessment covering API testing (ParaBank), database auditing (SQLite), and transfer test case design.

## Repository Structure

| Folder / File | Description |
| :--- | :--- |
| `02-api-postman/` | ParaBank REST API Postman collection (`parabank-collection.json`), environment (`parabank-environment.json`), Collection Runner results screenshot (`runner-results.png`), and negative test report (`negative-tests.md`). |
| `07-test-cases/` | Structured transfer test case suite (`transfer-test-cases.csv`). |
| `08-database/` | SQLite database audit queries (1–6) and documented data anomaly findings. |

## Section 2: API Testing (ParaBank)

* **Target:** `https://parabank.parasoft.com/parabank/services/bank`
* **Header:** `Accept: application/json` (required so ParaBank returns JSON instead of XML)
* **Part A — Chained Collection (6 Requests):** Login → List Accounts → Get One Account → List Transactions → Transfer Funds → Final Balance Check.
  * Requests are dynamically chained via environment variables (`baseUrl`, `username`, `password`, `customerId`, `fromAccountId`, `toAccountId`, `transferAmount`, `fromBalanceBefore`) with no hardcoded IDs or balances.
  * `pm.test` assertions verify HTTP `200`, response time `< 3000 ms`, required fields and types, and exact post-transfer balance deltas.
* **Part B — Negative Tests (`POST /transfer`):**
  * **N1 (Amount `0`):** Returned `200 OK` (**Bug** — missing `amount > 0` validation).
  * **N2 (Negative amount `-50`):** Returned `200 OK` (**Bug** — missing lower-bound validation).
  * **N3 (Non-numeric amount `abc`):** Returned `404 Not Found` (Pass; minor observation: `400 Bad Request` is more standard).
  * **N4 (Non-existent account ID):** Returned `400 Bad Request` (Pass).
  * **N5 (Amount larger than balance `999999999`):** Returned `200 OK` (**Bug** — missing insufficient-funds/overdraft guard).
  * **N6 (Missing `toAccountId` parameter):** Returned `400 Bad Request` (Pass).

## Section 7: Transfer Test Cases

* Documented in `07-test-cases/transfer-test-cases.csv`, aligned with the required column schema covering positive, boundary, and negative transfer scenarios.

## Section 8: Database Auditing (SQLite)

* Executed audit queries (1–6) against the SQLite database in DB Browser for SQLite and documented confirmed data anomalies in `08-database/`.

## Tools Used

* **Postman** — API chaining, `pm.test` assertions, Collection Runner
* **DB Browser for SQLite** — SQL auditing and anomaly inspection
* **VS Code & PowerShell** — Documentation, CSV/JSON management, and Git