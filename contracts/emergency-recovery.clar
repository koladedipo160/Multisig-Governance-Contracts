(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_INVALID_RECOVERY_ADDRESS (err u401))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u402))
(define-constant ERR_PROPOSAL_EXECUTED (err u403))
(define-constant ERR_PROPOSAL_CANCELLED (err u404))
(define-constant ERR_TOO_EARLY (err u405))
(define-constant ERR_EXPIRED (err u406))
(define-constant ERR_INSUFFICIENT_CONFIRMATIONS (err u407))
(define-constant ERR_ALREADY_CONFIRMED (err u408))
(define-constant ERR_DUPLICATE_RECOVERY_ADDRESS (err u409))

(define-data-var proposal-count uint u0)
(define-data-var required-recovery-confirmations uint u2)
(define-data-var emergency-timelock uint u4320)

(define-map recovery-addresses principal bool)
(define-map recovery-proposals
  uint
  {
    new-owners: (list 5 principal),
    new-threshold: uint,
    execute-at-block: uint,
    expires-at-block: uint,
    executed: bool,
    cancelled: bool,
    confirmations: uint,
    created-by: principal,
    created-at: uint
  }
)
(define-map proposal-confirmations
  { proposal-id: uint, recovery-address: principal }
  bool
)

(define-private (is-recovery-address (address principal))
  (default-to false (map-get? recovery-addresses address))
)

(define-private (get-proposal-confirmation (proposal-id uint) (recovery-address principal))
  (default-to false (map-get? proposal-confirmations { proposal-id: proposal-id, recovery-address: recovery-address }))
)

(define-public (add-recovery-address (recovery-address principal))
  (begin
    (asserts! (is-eq tx-sender contract-caller) ERR_UNAUTHORIZED)
    (asserts! (not (is-recovery-address recovery-address)) ERR_DUPLICATE_RECOVERY_ADDRESS)
    (map-set recovery-addresses recovery-address true)
    (ok true)
  )
)

(define-public (propose-recovery (new-owners (list 5 principal)) (new-threshold uint))
  (let 
    (
      (proposal-id (var-get proposal-count))
      (execute-block (+ stacks-block-height (var-get emergency-timelock)))
      (expire-block (+ execute-block u1008))
    )
    (begin
      (asserts! (is-recovery-address tx-sender) ERR_UNAUTHORIZED)
      (asserts! (and (> new-threshold u0) (<= new-threshold (len new-owners))) ERR_INVALID_RECOVERY_ADDRESS)
      (map-set recovery-proposals proposal-id {
        new-owners: new-owners,
        new-threshold: new-threshold,
        execute-at-block: execute-block,
        expires-at-block: expire-block,
        executed: false,
        cancelled: false,
        confirmations: u0,
        created-by: tx-sender,
        created-at: stacks-block-height
      })
      (var-set proposal-count (+ proposal-id u1))
      (ok proposal-id)
    )
  )
)

(define-public (confirm-recovery (proposal-id uint))
  (let ((proposal (unwrap! (map-get? recovery-proposals proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (begin
      (asserts! (is-recovery-address tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (get executed proposal)) ERR_PROPOSAL_EXECUTED)
      (asserts! (not (get cancelled proposal)) ERR_PROPOSAL_CANCELLED)
      (asserts! (not (get-proposal-confirmation proposal-id tx-sender)) ERR_ALREADY_CONFIRMED)
      (map-set proposal-confirmations { proposal-id: proposal-id, recovery-address: tx-sender } true)
      (map-set recovery-proposals proposal-id 
        (merge proposal { confirmations: (+ (get confirmations proposal) u1) }))
      (ok true)
    )
  )
)

(define-read-only (get-recovery-proposal (proposal-id uint))
  (map-get? recovery-proposals proposal-id)
)

(define-read-only (is-recovery-ready (proposal-id uint))
  (match (map-get? recovery-proposals proposal-id)
    proposal (and 
               (not (get executed proposal))
               (not (get cancelled proposal))
               (>= stacks-block-height (get execute-at-block proposal))
               (< stacks-block-height (get expires-at-block proposal))
               (>= (get confirmations proposal) (var-get required-recovery-confirmations)))
    false
  )
)
