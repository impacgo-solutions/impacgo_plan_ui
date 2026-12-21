/// Where each Plan integration lands in the IMPACGO ERP suite.
///
/// Every string below was taken from the module source, not invented:
///  * Make   - `backend/app/routers/mfg_*.py`, all under `/api/mfg` (JWT shared with HRMS).
///  * Chain  - `backend/data.py`, router prefix `/data`; documents are saved by number with
///             `PUT /data/docs/{type}/{number}` and then moved with `POST .../{action}`.
///  * Retail - `backend/app/domains/integration_gateway.py`, `/api/v1/gateway/...`, called with
///             `X-API-Key` (connector key `rk_...`) and `X-Tenant`, scoped per endpoint.
///  * HRMS   - `app/routers/attendance.py` (`/api/shifts`) and `recruitment.py` (`/api/job-openings`).
///  * Finance- `/api/fin/budgets`, `/api/fin/budgets/ledger-lines` (read only for Plan).
///
/// Modules share one tenant database (core_*, hcm_*, scm_*, fin_*, mfg_*, plan_*) and the ERP has no
/// event bus or webhooks yet (gap analysis I-10), so Plan keeps its own outbox and calls these APIs.
class ErpApi {
  ErpApi._();

  // ── Make ──────────────────────────────────────────────────────────────
  static const makeCreatePlan = 'POST /api/mfg/production-plans';
  static const makeReleasePlan = 'POST /api/mfg/production-plans/{id}/create-work-orders';
  static const makeSchedule = 'POST /api/mfg/work-orders/{id}/schedule';
  static const makeWorkOrders = 'GET /api/mfg/work-orders';
  static const makeDowntime = 'GET /api/mfg/downtime';
  static const makeSalesOrders = 'GET /api/mfg/sales-orders';
  static const makeItems = 'GET /api/mfg/items';

  // ── Chain ─────────────────────────────────────────────────────────────
  static const chainPurchaseRequest = 'PUT /data/docs/PR/{number}';
  static const chainTransfer = 'POST /data/stock/transfers';
  static const chainExpedite = 'PUT /data/docs/PO/{number}';
  static const chainStock = 'Shared tables · scm_stock_balances';
  static const chainReceipts = 'Shared tables · scm_* goods receipts';

  // ── Retail gateway ────────────────────────────────────────────────────
  static const retailSales = 'GET /api/v1/gateway/sales/summary';
  static const retailMovements = 'GET /api/v1/gateway/stock/movements';
  static const retailStock = 'GET /api/v1/gateway/stock';

  // ── HRMS ──────────────────────────────────────────────────────────────
  static const hrmsShifts = 'GET /api/shifts';
  static const hrmsJobOpening = 'POST /api/job-openings';

  // ── Finance ───────────────────────────────────────────────────────────
  static const financeBudgets = 'GET /api/fin/budgets';

  // ── Plan's own tables (plan_*) ────────────────────────────────────────
  static const planInternal = 'Plan database · plan_* tables';

  /// Endpoint recorded for an event whose caller gave none.
  static String defaultFor(String system) => switch (system) {
        'Make' => makeCreatePlan,
        'Chain' => chainPurchaseRequest,
        'Retail' => retailSales,
        'HRMS' => hrmsShifts,
        'Finance' => financeBudgets,
        _ => planInternal,
      };

  /// How a call to [system] is authenticated.
  static String securityFor(String system) => switch (system) {
        'Make' || 'HRMS' => 'JWT (HS256: sub, tenant_slug, company_id, tv); same secret and claims as HRMS and Make, TLS',
        'Chain' => 'JWT (as Make plus required role, jti, sid), TLS',
        'Retail' => 'Connector key in X-API-Key (rk_…) with X-Tenant; scopes per endpoint (sales:read, stock:read, items:read), 300 requests/min, TLS',
        'Finance' => 'JWT or Finance connector key, read-only access, TLS',
        _ => 'Internal to Plan; no network call',
      };
}
