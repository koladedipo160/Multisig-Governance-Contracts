(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u110))
(define-constant ERR_SCHEDULE_NOT_FOUND (err u300))
(define-constant ERR_SCHEDULE_EXECUTED (err u301))
(define-constant ERR_SCHEDULE_CANCELLED (err u302))
(define-constant ERR_TOO_EARLY (err u303))
(define-constant ERR_EXPIRED (err u304))
(define-constant ERR_INSUFFICIENT_CONFIRMATIONS (err u305))
(define-constant ERR_ALREADY_CONFIRMED (err u306))

(define-data-var schedule-count uint u0)
(define-data-var required-confirmations uint u2)
(define-data-var default-timelock uint u144)

(define-map owner-status principal bool)

(define-map scheduled-transactions
  uint
  {
    to: principal,
    amount: uint,
    execute-at-block: uint,
    expires-at-block: uint,
    executed: bool,
    cancelled: bool,
    confirmations: uint,
    created-by: principal,
    created-at: uint
  }
)

(define-map schedule-confirmations
  { schedule-id: uint, owner: principal }
  bool
)

(define-private (is-owner (address principal))
  (default-to false (map-get? owner-status address))
)

(define-private (get-schedule-confirmation (schedule-id uint) (owner principal))
  (default-to false (map-get? schedule-confirmations { schedule-id: schedule-id, owner: owner }))
)

(define-public (schedule-transaction (to principal) (amount uint) (delay-blocks uint))
  (let 
    (
      (schedule-id (var-get schedule-count))
      (execute-block (+ stacks-block-height (if (> delay-blocks (var-get default-timelock)) delay-blocks (var-get default-timelock))))
      (expire-block (+ execute-block u1008))
    )
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (> amount u0) ERR_INVALID_AMOUNT)
      (map-set scheduled-transactions schedule-id {
        to: to,
        amount: amount,
        execute-at-block: execute-block,
        expires-at-block: expire-block,
        executed: false,
        cancelled: false,
        confirmations: u0,
        created-by: tx-sender,
        created-at: stacks-block-height
      })
      (var-set schedule-count (+ schedule-id u1))
      (ok schedule-id)
    )
  )
)

(define-public (confirm-schedule (schedule-id uint))
  (let ((schedule (unwrap! (map-get? scheduled-transactions schedule-id) ERR_SCHEDULE_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed schedule)) ERR_SCHEDULE_EXECUTED)
      (asserts! (not (get cancelled schedule)) ERR_SCHEDULE_CANCELLED)
      (asserts! (not (get-schedule-confirmation schedule-id tx-sender)) ERR_ALREADY_CONFIRMED)
      (map-set schedule-confirmations { schedule-id: schedule-id, owner: tx-sender } true)
      (map-set scheduled-transactions schedule-id 
        (merge schedule { confirmations: (+ (get confirmations schedule) u1) }))
      (ok true)
    )
  )
)

(define-public (execute-scheduled (schedule-id uint))
  (let ((schedule (unwrap! (map-get? scheduled-transactions schedule-id) ERR_SCHEDULE_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed schedule)) ERR_SCHEDULE_EXECUTED)
      (asserts! (not (get cancelled schedule)) ERR_SCHEDULE_CANCELLED)
      (asserts! (>= stacks-block-height (get execute-at-block schedule)) ERR_TOO_EARLY)
      (asserts! (< stacks-block-height (get expires-at-block schedule)) ERR_EXPIRED)
      (asserts! (>= (get confirmations schedule) (var-get required-confirmations)) ERR_INSUFFICIENT_CONFIRMATIONS)
      (try! (as-contract (stx-transfer? (get amount schedule) tx-sender (get to schedule))))
      (map-set scheduled-transactions schedule-id (merge schedule { executed: true }))
      (ok true)
    )
  )
)

(define-public (cancel-schedule (schedule-id uint))
  (let ((schedule (unwrap! (map-get? scheduled-transactions schedule-id) ERR_SCHEDULE_NOT_FOUND)))
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed schedule)) ERR_SCHEDULE_EXECUTED)
      (asserts! (not (get cancelled schedule)) ERR_SCHEDULE_CANCELLED)
      (map-set scheduled-transactions schedule-id (merge schedule { cancelled: true }))
      (ok true)
    )
  )
)

(define-read-only (get-scheduled-transaction (schedule-id uint))
  (map-get? scheduled-transactions schedule-id)
)

(define-read-only (get-schedule-count)
  (var-get schedule-count)
)

(define-read-only (is-schedule-ready (schedule-id uint))
  (match (map-get? scheduled-transactions schedule-id)
    schedule (and 
               (not (get executed schedule))
               (not (get cancelled schedule))
               (>= stacks-block-height (get execute-at-block schedule))
               (< stacks-block-height (get expires-at-block schedule))
               (>= (get confirmations schedule) (var-get required-confirmations)))
    false
  )
)