(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ALREADY_CONFIRMED (err u105))
(define-constant ERR_INSUFFICIENT_CONFIRMATIONS (err u108))
(define-constant ERR_INVALID_AMOUNT (err u110))
(define-constant ERR_BATCH_NOT_FOUND (err u200))
(define-constant ERR_BATCH_EXECUTED (err u201))
(define-constant ERR_EMPTY_BATCH (err u202))
(define-constant ERR_BATCH_TOO_LARGE (err u203))
(define-constant ERR_BATCH_EXECUTION_FAILED (err u204))

(define-data-var batch-count uint u0)
(define-data-var required-confirmations uint u1)

(define-map owner-status principal bool)

(define-private (is-owner (address principal))
  (default-to false (map-get? owner-status address))
)

(define-map batch-transactions
  uint
  {
    transactions: (list 5 {to: principal, amount: uint}),
    executed: bool,
    confirmations: uint,
    created-at: uint,
    created-by: principal
  }
)

(define-map batch-confirmations
  { batch-id: uint, owner: principal }
  bool
)

(define-private (get-batch-confirmation (batch-id uint) (owner principal))
  (default-to false (map-get? batch-confirmations { batch-id: batch-id, owner: owner }))
)

(define-private (execute-single-transaction (tx {to: principal, amount: uint}))
  (stx-transfer? (get amount tx) (as-contract tx-sender) (get to tx))
)

(define-private (validate-batch-transaction (tx {to: principal, amount: uint}))
  (> (get amount tx) u0)
)

(define-public (submit-batch (transactions (list 5 {to: principal, amount: uint})))
  (let ((batch-id (var-get batch-count)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (> (len transactions) u0) ERR_EMPTY_BATCH)
      (asserts! (fold and (map validate-batch-transaction transactions) true) ERR_INVALID_AMOUNT)
      (map-set batch-transactions batch-id {
        transactions: transactions,
        executed: false,
        confirmations: u0,
        created-at: stacks-block-height,
        created-by: tx-sender
      })
      (var-set batch-count (+ batch-id u1))
      (ok batch-id)
    )
  )
)

(define-public (confirm-batch (batch-id uint))
  (let ((batch (unwrap! (map-get? batch-transactions batch-id) ERR_BATCH_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed batch)) ERR_BATCH_EXECUTED)
      (asserts! (not (get-batch-confirmation batch-id tx-sender)) ERR_ALREADY_CONFIRMED)
      (map-set batch-confirmations { batch-id: batch-id, owner: tx-sender } true)
      (map-set batch-transactions batch-id (merge batch { confirmations: (+ (get confirmations batch) u1) }))
      (ok true)
    )
  )
)

(define-public (execute-batch (batch-id uint))
  (let ((batch (unwrap! (map-get? batch-transactions batch-id) ERR_BATCH_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed batch)) ERR_BATCH_EXECUTED)
      (asserts! (>= (get confirmations batch) (var-get required-confirmations)) ERR_INSUFFICIENT_CONFIRMATIONS)
      (try! (fold execute-batch-fold (get transactions batch) (ok true)))
      (map-set batch-transactions batch-id (merge batch { executed: true }))
      (ok true)
    )
  )
)

(define-private (execute-batch-fold (tx {to: principal, amount: uint}) (prev-result (response bool uint)))
  (match prev-result
    success (as-contract (execute-single-transaction tx))
    error (err error)
  )
)

(define-read-only (get-batch (batch-id uint))
  (map-get? batch-transactions batch-id)
)

(define-read-only (get-batch-count)
  (var-get batch-count)
)

(define-read-only (is-batch-confirmed (batch-id uint) (owner principal))
  (get-batch-confirmation batch-id owner)
)
