# Mirjov Backoffice ERP

Bahasa Indonesia: [README.id.md](README.id.md)

An internal ERP backoffice for Mirjov, a furniture business behind the Svashta Home brand that has pieces built by partner factories. It covers the paperwork from a price request to the factory through delivery: quotations, invoices, purchase orders, work orders (SPK), goods receipts, delivery notes (surat jalan), shipping labels and multi-location inventory with FIFO costing.

The same repository also holds the public website `svashtahome.com` and its small CMS. All three are plain procedural PHP on MySQL, deployed by FTP to a cPanel shared host.

![Form Penawaran Harga with an approved price request](docs/screenshots/form-penawaran-harga.png)

## At a glance

- **What it is:** Back-office ERP for a furniture maker: quotations to delivery orders, multi-location FIFO inventory, manufacturing module.
- **Stack:** PHP 8 (procedural, no framework), MySQL/MariaDB, vanilla JS, FPDF/FPDI, own XLSX reader and writer, GitHub Actions FTP deploy.
- **My role:** Built alone: process mapping with the client, data model, code, deployment.
- **How it was built:** 24 of the 25 commits made before the 1 Dec 2026 README update were made with Claude Code (Anthropic's AI coding agent) and carry its co-author tag. I set the requirements, then reviewed, tested and shipped each change.
- **Period:** Jul – Nov 2026.

The public site in `svashtahome/` is built on Reign, a commercial Bootstrap template; its demo pages are still in `svashtahome/homes/`. The back office, the CMS and the PHP pages that read the CMS database are written for this project.

## Timeline

From the commit history of this repo (files with client data were removed from history on 1 Dec 2026; the code history is intact).

| Date | What changed |
|---|---|
| 31 Jul 2026 | Backup of the existing back office, public site and ERP base imported as the starting point |
| 1 Sep 2026 | Master User gets a location field; Staff Admin and Staff Gudang roles; Master Barang gets its own permission |
| 4 Sep 2026 | GitHub Actions deploy to cPanel over FTPS; one-time migration for the manufacturing approval, QC and billing tables |
| 24 Sep 2026 | Form Penawaran Harga gets approval, QC file uploads and down payment / final payment billing |
| 5–6 Oct 2026 | Public site reworked from the client's Canva notes (hero, services carousel, contact, product list), deploy extended to website, CMS and shared code |
| 6 Oct 2026 | Live site rolled back to before the Canva batch; the work moved to the `website-canva` branch |
| 16 Oct 2026 | Setup guide for moving to another machine |

## The problem it solves

Before this, forms such as the delivery note were filled in by hand (the code keeps "the printed format used manually so far"), and a price request, its approval and the invoices that follow were separate documents. Stock sits in more than one place: own warehouses and goods left at vendors (`find_or_create_vendor_warehouse()` in `stock.php`). Without one ledger there is no reliable count or cost per unit per location.

The backoffice puts each step in one place and keeps the link between documents:

- A price request (Form Penawaran Harga) is created by the brand side ("MJ" in the code), priced line by line by the factory side ("MMT"), then approved by MJ. Only an approved request can be billed for a down payment, and the final payment stays locked until six QC files are uploaded.
- Every stock movement is a row in one ledger, so stock per location and the cost of goods come from the same data.
- Document numbers follow the formats the team already printed by hand, for example `0001-MJ-XII-26` and `0001/SJ/MJ/XII/26`.

## Who uses it

- **Owner**: sees everything, manages roles and users.
- **Admin and warehouse staff**: roles are per organization, with a permission matrix per module (view, create, edit, delete, print). Staff can be pinned to one warehouse and then only see and post documents for that location.
- **Factory side**: fills prices, timelines and remarks on price-request lines and uploads QC files.

## Main features

Manufaktur module group (the current focus of development):

- **Form Penawaran Harga**: price request with spec per line (size, material, finishing, wood, top coat, deadline). The factory fills cost components per line (frame, finishing, components, packaging, QC, other). Approval is stored with who and when. Down payment and final payment invoices hang off the document; the final payment checks for 6 required QC uploads (`MP_QC_TYPES` in `manufaktur-penawaran.php`).
- **Form Product Series (PO)**: purchase order to a vendor with per-line components and attachments.
- **Form Surat Jalan**: delivery note to a customer or a transfer to another warehouse. Saving a new one consumes stock FIFO from the source warehouse; a transfer books the same cost into the target warehouse.
- **Form Label**: printable shipping labels with fragile / handle-with-care / keep-dry icons.
- **Inventory report**: stock and value per location and category, drill-down per product, a stock card that links every movement back to its source document, Excel export with product photos.
- **Input Saldo Awal**: opening stock per location, typed in or uploaded from the same `.xlsx` the export produces.
- PDF and print views for price requests, POs, delivery notes and labels.

Older general modules: quotations with product tiers and bill of materials, invoices with DP or full payment, purchase orders, SPK work orders that consume materials, goods receipts, delivery orders, receipts (kuitansi), master data, a kanban view of the product master, and a project flow page.

| Inventory per location | Stock card with source documents | Delivery note |
|---|---|---|
| ![Inventory report](docs/screenshots/inventory-report.png) | ![Product info and stock card](docs/screenshots/product-info-kartu-stok.png) | ![Form Surat Jalan](docs/screenshots/form-surat-jalan.png) |

Screenshots were taken on a local copy with fictional data (see [Run it locally](#run-it-locally)).

## Architecture

```mermaid
flowchart LR
    subgraph clients[Browser]
        U[Staff and owner]
        V[Website visitor]
        A[CMS admin]
    end

    subgraph host[cPanel shared host]
        BO["backoffice.svashtahome.com/<br/>51 PHP pages"]
        BS["backoffice-shared/<br/>auth, db, stock, xlsx<br/>(outside webroot)"]
        WEB["svashtahome/<br/>public site"]
        CMS["svashtahome-cms/<br/>admin panel"]
        SH["shared/<br/>config, db, upload<br/>(outside webroot)"]
        DB1[(Backoffice DB)]
        DB2[(CMS DB)]
    end

    GH[GitHub Actions<br/>FTPS deploy on push to main]

    U --> BO --> BS --> DB1
    V --> WEB --> SH --> DB2
    A --> CMS --> SH
    GH -. uploads .-> BO & BS & WEB & CMS & SH
```

Request flow inside the backoffice: every page `require`s `includes/header.php`, which loads `backoffice-shared/auth.php`. That file starts the session, checks login and the active organization, and exposes `require_module_access()`. The page then handles its own POST actions (each one checks the CSRF token and the permission for that action) and renders HTML. There is no router, no framework and no Composer.

The price-request flow, as coded in `manufaktur-penawaran.php`:

```mermaid
stateDiagram-v2
    [*] --> draft: MJ creates request with specs
    draft --> draft: MMT fills cost lines and timeline
    draft --> diproses: MJ approves (approved_by, approved_at)
    diproses --> diproses: Tagihan DP allowed
    diproses --> diproses: MMT uploads 6 QC files, Tagihan Pelunasan unlocked
    diproses --> selesai: status set by hand
    draft --> void
    diproses --> void
```

Status values in the code: `draft`, `diajukan`, `diproses`, `selesai`, `void`. Approval moves the document to `diproses`; the other changes are made from a dropdown.

## Data model

The backoffice database is multi-tenant: every business table carries `organization_id`.

```mermaid
erDiagram
    users ||--o{ user_organization_roles : "member of"
    organizations ||--o{ user_organization_roles : has
    roles ||--o{ user_organization_roles : grants
    roles ||--o{ role_module_access : "can view/create/edit/delete/print"
    organizations ||--o{ warehouses : owns
    organizations ||--o{ products : owns
    organizations ||--o{ doc_counters : "numbering per type and year"
    products ||--o{ stock_ledger : moves
    warehouses ||--o{ stock_ledger : holds
    manufaktur_penawaran ||--o{ manufaktur_penawaran_lines : has
    manufaktur_penawaran_lines ||--o{ manufaktur_penawaran_line_prices : "cost components"
    manufaktur_penawaran ||--o{ manufaktur_penawaran_qc : "QC files"
    manufaktur_penawaran ||--o{ manufaktur_tagihan : "DP / pelunasan"
    manufaktur_surat_jalan ||--o{ manufaktur_surat_jalan_lines : has
    stock_opening_balance ||--o{ stock_opening_balance_lines : has
    quotations ||--o{ quotation_lines : has
    invoices ||--o{ invoice_lines : has
    purchase_orders ||--o{ po_lines : has
```

`stock_ledger` is the only source of stock. Each `in` row keeps `qty_remaining` and `unit_cost`; an `out` consumes the oldest `in` rows first and stores the weighted cost it took. `ref_type` + `ref_id` point back to the document (`opening_balance`, `goods_receipt`, `delivery_order`, `spk_material`, `manufaktur_surat_jalan`).

Schema sources in `sql/`: `wujud-erp-schema-DEPLOY-READY.sql` (structure dump, 32 tables, the most complete file), the older `backoffice-schema*.sql` and `backoffice-ALL-COMBINED.sql`, dated migrations, and `schema.sql` for the CMS. See [Limitations](#limitations) for what is missing.

## Stack

- PHP 8 (procedural), PDO with real prepared statements (`ATTR_EMULATE_PREPARES = false`)
- MySQL / MariaDB, InnoDB, `utf8mb4`
- Vanilla JS (`assets/js/app.js`, 127 lines) and one CSS file (283 lines)
- FPDF + FPDI vendored under `vendor-lite/` for PDFs
- Own `.xlsx` writer and reader on top of `ZipArchive`, `GD` and `SimpleXML`
- GitHub Actions + `SamKirkland/FTP-Deploy-Action` over FTPS to cPanel

## Repository layout

```
backoffice.svashtahome.com/   Backoffice webroot (51 PHP pages, assets, vendor-lite)
backoffice-shared/            Backoffice code outside the webroot: auth, db, stock, xlsx, config
svashtahome/                  Public website (theme HTML + PHP pages that read the CMS DB)
svashtahome-cms/              CMS admin: homepage, products, projects, blog, orders, admins
shared/                       Config, db and upload helpers for website + CMS
sql/                          Schema dumps and migrations for both databases
wujud-erp/                    Earlier ERP prototypes and architecture notes
cms studio/, others doc/      Design handoff files and reference documents
docs/                         Screenshots and local development files
```

## Run it locally

Tested on macOS with PHP 8.3 and MariaDB 13.1 on 1 Dec 2026. Windows/XAMPP steps are in [DEV-SETUP.md](DEV-SETUP.md).

The SQL in `sql/` alone does not produce a database the current code can use (see Limitations). `docs/local-dev/schema-patch.sql` fills the gap for local work only.

```bash
git clone https://github.com/chunandika90/mirjov.git && cd mirjov

# 1. Database
mysql -u root -e "CREATE DATABASE mirjov_backoffice_local CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
mysql -u root mirjov_backoffice_local < sql/wujud-erp-schema-DEPLOY-READY.sql
mysql -u root mirjov_backoffice_local < sql/2026-07-31-user-tax-fields.sql
mysql -u root mirjov_backoffice_local < docs/local-dev/schema-patch.sql
mysql -u root mirjov_backoffice_local < sql/2026-09-04-manufaktur-approval-qc-tagihan.sql

# 2. Config (both files are git-ignored)
cp backoffice-shared/config.example.php backoffice-shared/config.php
cp backoffice-shared/config.local.example.php backoffice-shared/config.local.php
#    edit config.local.php: DB_NAME = mirjov_backoffice_local, your DB user/password,
#    APP_URL = http://localhost:8092

# 3. Start
php -S localhost:8092 -t backoffice.svashtahome.com
```

4. Open `http://localhost:8092/register.php` and create an account. Registration creates an organization and an Owner role with full access.
5. Optional demo data: `mysql -u root mirjov_backoffice_local < docs/local-dev/demo-data.sql` adds 2 warehouses, 3 categories, 7 products, 3 contacts and 2 projects (all fictional) to the newest organization. Then enter opening stock in **Input Saldo Awal** and create a **Form Surat Jalan** to see FIFO at work.

What was checked on that run: all 31 list and form pages return 200 without PHP errors (`index.php` redirects); opening stock of 40 units at Rp 1,450,000 plus 30 at Rp 1,520,000, then a delivery note for 50, left 20 units and booked an out cost of Rp 1,464,000 per unit; creating a DP invoice before approval was refused; the final-payment invoice was refused while the QC files were missing (the unlocked path after upload was not tested); the price-request PDF, the inventory `.xlsx` export and the print views rendered. All 160 tracked PHP files pass `php -l`.

The website and CMS run the same way with `shared/config.php` and the CMS database from DEV-SETUP (`php -S localhost:8090 -t svashtahome`, `php -S localhost:8091 -t svashtahome-cms`). The homepage falls back to built-in content when the CMS tables are empty.

## Technical decisions visible in the code

- **No framework, no Composer.** The host gives no shell access to install packages, so PDF comes from vendored FPDF/FPDI and Excel files from a hand-written reader and writer (`xlsx_writer.php`, 244 lines; `xlsx_reader.php`, 117 lines).
- **Shared code and config outside the webroot.** `backoffice-shared/` and `shared/` sit next to the public folders, so `config.php` cannot be fetched by URL. `config.example.php` switches to `config.local.php` automatically under `php -S` or on `localhost`.
- **One user, many organizations.** `users` is global; membership, role and an optional warehouse restriction live in `user_organization_roles`. The permission matrix is cached in the session on login or org switch.
- **Ledger instead of a stock column.** Stock is always `SUM(qty_remaining)` from `stock_ledger`, which gives FIFO cost and a full audit trail per document.
- **Race-safe numbering.** `doc_counters` is read with `SELECT ... FOR UPDATE` inside the transaction. Manufaktur PO uses type `MPO` because the column's case-insensitive collation would make `po` and `PO` share one counter.
- **Snapshots on documents.** Product names, terms and invoice amounts are copied onto the document when it is created, so editing a master record later does not change issued paperwork.
- **Soft delete.** Transactions and master data get `deleted_by` / `deleted_at`. Hard delete only happens after checking the row is not referenced by the older modules.
- **Location lock enforced on the server.** For staff pinned to one warehouse, the form field is read-only in the UI and overwritten again in the POST handler.
- **Hosting workarounds written down.** `auth.php` always calls `ob_start()` because the host's `output_buffering=4096` made redirects fail after the sidebar HTML; `DOKUMENTASI_ARSITEKTUR.md` also covers OPcache staleness on LiteSpeed.

More detail: [DOKUMENTASI_ARSITEKTUR.md](DOKUMENTASI_ARSITEKTUR.md) (Indonesian).

## Limitations

- **The repo cannot rebuild the production database.** Of the 16 tables the Manufaktur pages use (including `stock_opening_balance`), only `manufaktur_penawaran_qc` and `manufaktur_tagihan` have a migration. The Master Barang tables (`product_categories`, `product_subcategories`, `product_photos`, `product_audit_log`), the `deleted_at` / `deleted_by` columns on almost every table, `roles.is_production_role`, `user_organization_roles.warehouse_id` and seven `products` columns are also missing. `docs/local-dev/schema-patch.sql` is a reconstruction from the code; the real structure has to be exported from the server and committed as a migration.
- **No automated tests.** Checks are manual. A Playwright branch (`chore/playwright-e2e`) exists but is not merged.
- **Public self-registration.** `register.php` lets anyone create a new organization. Data stays isolated per organization, but the page is open on the production host.
- **Stock is consumed after the delivery note commits.** If a line has too little stock the note is still saved and a warning is shown, so the ledger and the paper can disagree until someone fixes it.
- **Session-cached permissions.** A role or location change applies only after the user logs in again or switches organization.
- **Manual one-off migrations.** Schema changes on the host are run through PHP pages (for example `manufaktur-migrate-qc-tagihan.php`, Owner-only with CSRF) that must be deleted afterwards.
- **Deploy on every push to `main`.** There is no staging environment.
