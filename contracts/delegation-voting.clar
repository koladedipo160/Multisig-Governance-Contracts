(define-constant ERR_UNAUTHORIZED (err u500))
(define-constant ERR_INVALID_DELEGATE (err u501))
(define-constant ERR_DELEGATION_NOT_FOUND (err u502))
(define-constant ERR_DELEGATION_EXPIRED (err u503))
(define-constant ERR_ALREADY_DELEGATED (err u504))
(define-constant ERR_SELF_DELEGATION (err u505))

(define-data-var delegation-count uint u0)

(define-map owner-status principal bool)

(define-map delegations
  { owner: principal, delegate: principal }
  {
    expires-at-block: uint,
    active: bool,
    created-at: uint
  }
)

(define-map delegation-history
  uint
  {
    owner: principal,
    delegate: principal,
    action: (string-ascii 10),
    block-height: uint
  }
)

(define-private (is-owner (address principal))
  (default-to false (map-get? owner-status address))
)

(define-public (delegate-voting-power (delegate principal) (duration-blocks uint))
  (let 
    (
      (expiry-block (+ stacks-block-height duration-blocks))
      (history-id (var-get delegation-count))
    )
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (is-eq tx-sender delegate)) ERR_SELF_DELEGATION)
      (asserts! (> duration-blocks u0) ERR_INVALID_DELEGATE)
      (map-set delegations { owner: tx-sender, delegate: delegate } {
        expires-at-block: expiry-block,
        active: true,
        created-at: stacks-block-height
      })
      (map-set delegation-history history-id {
        owner: tx-sender,
        delegate: delegate,
        action: "delegated",
        block-height: stacks-block-height
      })
      (var-set delegation-count (+ history-id u1))
      (ok expiry-block)
    )
  )
)

(define-public (revoke-delegation (delegate principal))
  (let 
    (
      (delegation (unwrap! (map-get? delegations { owner: tx-sender, delegate: delegate }) ERR_DELEGATION_NOT_FOUND))
      (history-id (var-get delegation-count))
    )
    (begin
      (asserts! (is-owner tx-sender) ERR_UNAUTHORIZED)
      (asserts! (get active delegation) ERR_DELEGATION_NOT_FOUND)
      (map-set delegations { owner: tx-sender, delegate: delegate } 
        (merge delegation { active: false }))
      (map-set delegation-history history-id {
        owner: tx-sender,
        delegate: delegate,
        action: "revoked",
        block-height: stacks-block-height
      })
      (var-set delegation-count (+ history-id u1))
      (ok true)
    )
  )
)

(define-read-only (is-delegate-active (owner principal) (delegate principal))
  (match (map-get? delegations { owner: owner, delegate: delegate })
    delegation (and 
                 (get active delegation)
                 (< stacks-block-height (get expires-at-block delegation)))
    false
  )
)

(define-read-only (get-delegation (owner principal) (delegate principal))
  (map-get? delegations { owner: owner, delegate: delegate })
)

(define-read-only (get-delegation-history (history-id uint))
  (map-get? delegation-history history-id)
)

(define-read-only (get-total-delegations)
  (var-get delegation-count)
)
