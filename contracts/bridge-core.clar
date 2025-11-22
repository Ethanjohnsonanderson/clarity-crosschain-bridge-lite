;; title: bridge-core
;; version: 1.0.0
;; summary: Cross-chain bridge for wrapping assets between Stacks and other chains
;; description: Manages asset locking, validator signatures, and wrapped token minting/burning

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_ALREADY_PROCESSED (err u102))
(define-constant ERR_INVALID_SIGNATURES (err u103))
(define-constant ERR_BRIDGE_PAUSED (err u104))
(define-constant ERR_NOT_VALIDATOR (err u105))
(define-constant ERR_INSUFFICIENT_SIGNATURES (err u106))
(define-constant ERR_INVALID_NONCE (err u107))
(define-constant ERR_TRANSFER_FAILED (err u108))
(define-constant ERR_NOT_INITIALIZED (err u109))
(define-constant ERR_ALREADY_INITIALIZED (err u110))

;; Data Variables
(define-data-var bridge-paused bool false)
(define-data-var signature-threshold uint u2)
(define-data-var total-locked uint u0)
(define-data-var total-wrapped uint u0)
(define-data-var nonce-counter uint u0)
(define-data-var initialized bool false)

;; Data Maps
(define-map validators principal bool)
(define-map validator-count uint uint)

(define-map lock-records
  uint
  {
    user: principal,
    amount: uint,
    destination: (string-ascii 66),
    timestamp: uint,
    processed: bool
  }
)

(define-map mint-records
  uint
  {
    recipient: principal,
    amount: uint,
    source-chain: (string-ascii 20),
    processed: bool
  }
)

(define-map burn-records
  uint
  {
    user: principal,
    amount: uint,
    destination: (string-ascii 66),
    timestamp: uint,
    processed: bool
  }
)

(define-map user-balances principal uint)
(define-map processed-nonces uint bool)

;; Private Functions
(define-private (is-validator (validator principal))
  (default-to false (map-get? validators validator))
)

(define-private (increment-nonce)
  (let ((current-nonce (var-get nonce-counter)))
    (var-set nonce-counter (+ current-nonce u1))
    current-nonce
  )
)

(define-private (update-balance (user principal) (amount uint) (add bool))
  (let ((current-balance (default-to u0 (map-get? user-balances user))))
    (if add
      (map-set user-balances user (+ current-balance amount))
      (if (>= current-balance amount)
        (begin
          (map-set user-balances user (- current-balance amount))
          true
        )
        false
      )
    )
  )
)

;; Admin Functions
(define-public (initialize (initial-validators (list 10 principal)) (threshold uint))
  (begin
    (asserts! (not (var-get initialized)) ERR_ALREADY_INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> threshold u0) (err u111))
    (var-set signature-threshold threshold)
    (var-set initialized true)
    (ok (fold add-validator-internal initial-validators u0))
  )
)

(define-private (add-validator-internal (validator principal) (count uint))
  (begin
    (map-set validators validator true)
    (+ count u1)
  )
)

(define-public (add-validator (validator principal))
  (begin
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set validators validator true)
    (ok true)
  )
)

(define-public (remove-validator (validator principal))
  (begin
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-delete validators validator)
    (ok true)
  )
)

(define-public (set-signature-threshold (new-threshold uint))
  (begin
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-threshold u0) ERR_INVALID_AMOUNT)
    (var-set signature-threshold new-threshold)
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set bridge-paused (not (var-get bridge-paused)))
    (ok (var-get bridge-paused))
  )
)

;; User Functions
(define-public (lock-tokens (amount uint) (destination (string-ascii 66)))
  (let ((lock-nonce (increment-nonce)))
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (not (var-get bridge-paused)) ERR_BRIDGE_PAUSED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set lock-records lock-nonce {
      user: tx-sender,
      amount: amount,
      destination: destination,
      timestamp: stacks-block-height,
      processed: false
    })
    (var-set total-locked (+ (var-get total-locked) amount))
    (ok lock-nonce)
  )
)

(define-public (mint-wrapped (amount uint) (recipient principal) (nonce uint) (validator-sigs (list 10 principal)))
  (let ((sig-count (len validator-sigs)))
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (not (var-get bridge-paused)) ERR_BRIDGE_PAUSED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-none (map-get? processed-nonces nonce)) ERR_ALREADY_PROCESSED)
    (asserts! (>= sig-count (var-get signature-threshold)) ERR_INSUFFICIENT_SIGNATURES)
    (asserts! (fold verify-validator validator-sigs true) ERR_INVALID_SIGNATURES)
    (map-set processed-nonces nonce true)
    (update-balance recipient amount true)
    (var-set total-wrapped (+ (var-get total-wrapped) amount))
    (ok true)
  )
)

(define-private (verify-validator (validator principal) (valid bool))
  (and valid (is-validator validator))
)

(define-public (burn-wrapped (amount uint) (destination (string-ascii 66)))
  (let ((burn-nonce (increment-nonce)))
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (not (var-get bridge-paused)) ERR_BRIDGE_PAUSED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (update-balance tx-sender amount false) ERR_INVALID_AMOUNT)
    (map-set burn-records burn-nonce {
      user: tx-sender,
      amount: amount,
      destination: destination,
      timestamp: stacks-block-height,
      processed: false
    })
    (var-set total-wrapped (- (var-get total-wrapped) amount))
    (ok burn-nonce)
  )
)

(define-public (unlock-tokens (lock-nonce uint) (validator-sigs (list 10 principal)))
  (let (
    (lock-data (unwrap! (map-get? lock-records lock-nonce) ERR_INVALID_NONCE))
    (sig-count (len validator-sigs))
  )
    (asserts! (var-get initialized) ERR_NOT_INITIALIZED)
    (asserts! (not (get processed lock-data)) ERR_ALREADY_PROCESSED)
    (asserts! (>= sig-count (var-get signature-threshold)) ERR_INSUFFICIENT_SIGNATURES)
    (asserts! (fold verify-validator validator-sigs true) ERR_INVALID_SIGNATURES)
    (try! (as-contract (stx-transfer? (get amount lock-data) tx-sender (get user lock-data))))
    (map-set lock-records lock-nonce (merge lock-data { processed: true }))
    (var-set total-locked (- (var-get total-locked) (get amount lock-data)))
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-validator (validator principal))
  (ok (is-validator validator))
)

(define-read-only (get-bridge-status)
  (ok {
    paused: (var-get bridge-paused),
    threshold: (var-get signature-threshold),
    total-locked: (var-get total-locked),
    total-wrapped: (var-get total-wrapped),
    initialized: (var-get initialized)
  })
)

(define-read-only (get-lock-details (lock-nonce uint))
  (ok (map-get? lock-records lock-nonce))
)

(define-read-only (get-burn-details (burn-nonce uint))
  (ok (map-get? burn-records burn-nonce))
)

(define-read-only (get-user-balance (user principal))
  (ok (default-to u0 (map-get? user-balances user)))
)

(define-read-only (get-total-locked)
  (ok (var-get total-locked))
)

(define-read-only (get-total-wrapped)
  (ok (var-get total-wrapped))
)

(define-read-only (is-nonce-processed (nonce uint))
  (ok (default-to false (map-get? processed-nonces nonce)))
)
