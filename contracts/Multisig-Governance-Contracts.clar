(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_THRESHOLD (err u101))
(define-constant ERR_INVALID_OWNER (err u102))
(define-constant ERR_DUPLICATE_OWNER (err u103))
(define-constant ERR_TRANSACTION_NOT_FOUND (err u104))
(define-constant ERR_ALREADY_CONFIRMED (err u105))
(define-constant ERR_NOT_CONFIRMED (err u106))
(define-constant ERR_TRANSACTION_EXECUTED (err u107))
(define-constant ERR_INSUFFICIENT_CONFIRMATIONS (err u108))
(define-constant ERR_EXECUTION_FAILED (err u109))
(define-constant ERR_INVALID_AMOUNT (err u110))

(define-data-var owners (list 10 principal) (list tx-sender))
(define-data-var required-confirmations uint u1)
(define-data-var transaction-count uint u0)

(define-map transactions
  uint
  {
    to: principal,
    amount: uint,
    executed: bool,
    confirmations: uint,
    created-at: uint
  }
)

(define-map confirmations
  { transaction-id: uint, owner: principal }
  bool
)

(define-map owner-status principal bool)

(define-private (is-owner (address principal))
  (default-to false (map-get? owner-status address))
)

(define-private (get-confirmation (tx-id uint) (owner principal))
  (default-to false (map-get? confirmations { transaction-id: tx-id, owner: owner }))
)

(define-public (initialize (initial-owners (list 10 principal)) (threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (and (> threshold u0) (<= threshold (len initial-owners))) ERR_INVALID_THRESHOLD)
    (asserts! (> (len initial-owners) u0) ERR_INVALID_OWNER)
    (var-set owners initial-owners)
    (var-set required-confirmations threshold)
    (map set-owner-status initial-owners)
    (ok true)
  )
)

(define-private (set-owner-status (owner principal))
  (map-set owner-status owner true)
)

(define-public (add-owner (new-owner principal))
  (let ((current-owners (var-get owners)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (is-owner new-owner)) ERR_DUPLICATE_OWNER)
      (asserts! (< (len current-owners) u10) ERR_INVALID_OWNER)
      (var-set owners (unwrap-panic (as-max-len? (append current-owners new-owner) u10)))
      (map-set owner-status new-owner true)
      (ok true)
    )
  )
)

(define-public (remove-owner (owner-to-remove principal))
  (let ((current-owners (var-get owners)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (is-owner owner-to-remove) ERR_INVALID_OWNER)
      (asserts! (> (len current-owners) u1) ERR_INVALID_OWNER)
      (var-set owners (filter is-not-removed-owner current-owners))
      (map-delete owner-status owner-to-remove)
      (ok true)
    )
  )
)

(define-private (is-not-removed-owner (owner principal))
  (not (is-eq owner tx-sender))
)

(define-public (change-threshold (new-threshold uint))
  (begin
    (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
    (asserts! (and (> new-threshold u0) (<= new-threshold (len (var-get owners)))) ERR_INVALID_THRESHOLD)
    (var-set required-confirmations new-threshold)
    (ok true)
  )
)

(define-public (submit-transaction (to principal) (amount uint))
  (let ((tx-id (var-get transaction-count)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (> amount u0) ERR_INVALID_AMOUNT)
      (map-set transactions tx-id {
        to: to,
        amount: amount,
        executed: false,
        confirmations: u0,
        created-at: stacks-block-height
      })
      (var-set transaction-count (+ tx-id u1))
      (ok tx-id)
    )
  )
)

(define-public (confirm-transaction (tx-id uint))
  (let ((tx (unwrap! (map-get? transactions tx-id) ERR_TRANSACTION_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed tx)) ERR_TRANSACTION_EXECUTED)
      (asserts! (not (get-confirmation tx-id tx-sender)) ERR_ALREADY_CONFIRMED)
      (map-set confirmations { transaction-id: tx-id, owner: tx-sender } true)
      (map-set transactions tx-id (merge tx { confirmations: (+ (get confirmations tx) u1) }))
      (ok true)
    )
  )
)

(define-public (revoke-confirmation (tx-id uint))
  (let ((tx (unwrap! (map-get? transactions tx-id) ERR_TRANSACTION_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed tx)) ERR_TRANSACTION_EXECUTED)
      (asserts! (get-confirmation tx-id tx-sender) ERR_NOT_CONFIRMED)
      (map-delete confirmations { transaction-id: tx-id, owner: tx-sender })
      (map-set transactions tx-id (merge tx { confirmations: (- (get confirmations tx) u1) }))
      (ok true)
    )
  )
)

(define-public (execute-transaction (tx-id uint))
  (let ((tx (unwrap! (map-get? transactions tx-id) ERR_TRANSACTION_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed tx)) ERR_TRANSACTION_EXECUTED)
      (asserts! (>= (get confirmations tx) (var-get required-confirmations)) ERR_INSUFFICIENT_CONFIRMATIONS)
      (asserts! (>= (stx-get-balance (as-contract tx-sender)) (get amount tx)) ERR_INVALID_AMOUNT)
      (try! (as-contract (stx-transfer? (get amount tx) tx-sender (get to tx))))
      (map-set transactions tx-id (merge tx { executed: true }))
      (ok true)
    )
  )
)

(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (stx-transfer? amount tx-sender (as-contract tx-sender))
  )
)

(define-read-only (get-owners)
  (var-get owners)
)

(define-read-only (get-required-confirmations)
  (var-get required-confirmations)
)

(define-read-only (get-transaction-count)
  (var-get transaction-count)
)

(define-read-only (get-transaction (tx-id uint))
  (map-get? transactions tx-id)
)

(define-read-only (is-confirmed (tx-id uint) (owner principal))
  (get-confirmation tx-id owner)
)

(define-read-only (get-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-transaction-executable (tx-id uint))
  (match (map-get? transactions tx-id)
    tx (and 
         (not (get executed tx))
         (>= (get confirmations tx) (var-get required-confirmations))
         (>= (stx-get-balance (as-contract tx-sender)) (get amount tx)))
    false
  )
)

(map-set owner-status CONTRACT_OWNER true)
