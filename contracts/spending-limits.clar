(define-constant ERR_UNAUTHORIZED (err u600))
(define-constant ERR_INVALID_LIMIT (err u601))
(define-constant ERR_LIMIT_EXCEEDED (err u602))
(define-constant ERR_PERIOD_TOO_SHORT (err u603))
(define-constant ERR_INVALID_AMOUNT (err u604))

(define-data-var per-transaction-limit uint u1000000000)
(define-data-var periodic-limit uint u5000000000)
(define-data-var limit-period-blocks uint u144)
(define-data-var current-period-start uint u0)
(define-data-var current-period-spent uint u0)

(define-map owner-status principal bool)
(define-map spending-history
  uint
  {
    amount: uint,
    block-height: uint,
    period-total: uint
  }
)

(define-data-var history-count uint u0)

(define-private (is-owner (address principal))
  (default-to false (map-get? owner-status address))
)

(define-private (is-new-period)
  (>= stacks-block-height (+ (var-get current-period-start) (var-get limit-period-blocks)))
)

(define-private (reset-period)
  (begin
    (var-set current-period-start stacks-block-height)
    (var-set current-period-spent u0)
  )
)

(define-public (set-spending-limits (per-tx-limit uint) (period-limit uint) (period-blocks uint))
  (begin
    (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> per-tx-limit u0) ERR_INVALID_LIMIT)
    (asserts! (> period-limit u0) ERR_INVALID_LIMIT)
    (asserts! (>= period-limit per-tx-limit) ERR_INVALID_LIMIT)
    (asserts! (>= period-blocks u10) ERR_PERIOD_TOO_SHORT)
    (var-set per-transaction-limit per-tx-limit)
    (var-set periodic-limit period-limit)
    (var-set limit-period-blocks period-blocks)
    (ok true)
  )
)

(define-public (validate-spending-limit (amount uint))
  (let 
    (
      (history-id (var-get history-count))
      (new-period-spent (if (is-new-period) amount (+ (var-get current-period-spent) amount)))
    )
    (begin
      (asserts! (> amount u0) ERR_INVALID_AMOUNT)
      (asserts! (<= amount (var-get per-transaction-limit)) ERR_LIMIT_EXCEEDED)
      (if (is-new-period) (reset-period) false)
      (asserts! (<= new-period-spent (var-get periodic-limit)) ERR_LIMIT_EXCEEDED)
      (var-set current-period-spent new-period-spent)
      (map-set spending-history history-id {
        amount: amount,
        block-height: stacks-block-height,
        period-total: new-period-spent
      })
      (var-set history-count (+ history-id u1))
      (ok true)
    )
  )
)

(define-read-only (get-limits)
  {
    per-transaction: (var-get per-transaction-limit),
    periodic: (var-get periodic-limit),
    period-blocks: (var-get limit-period-blocks)
  }
)

(define-read-only (get-current-period-status)
  {
    period-start: (var-get current-period-start),
    spent: (var-get current-period-spent),
    remaining: (- (var-get periodic-limit) (var-get current-period-spent)),
    blocks-until-reset: (- (+ (var-get current-period-start) (var-get limit-period-blocks)) stacks-block-height)
  }
)

(define-read-only (get-spending-history (history-id uint))
  (map-get? spending-history history-id)
)
