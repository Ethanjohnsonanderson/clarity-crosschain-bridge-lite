;; title: wrapped-token
;; version: 1.0.0
;; summary: Fungible token implementation for wrapped cross-chain assets
;; description: SIP-010 compliant token for representing bridged assets

;; Token Definitions
(define-fungible-token wrapped-asset)

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant TOKEN_NAME "Wrapped Bridge Asset")
(define-constant TOKEN_SYMBOL "WBA")
(define-constant TOKEN_DECIMALS u6)

(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_AMOUNT (err u201))
(define-constant ERR_INSUFFICIENT_BALANCE (err u202))
(define-constant ERR_TRANSFER_FAILED (err u203))
(define-constant ERR_NOT_MINTER (err u204))
(define-constant ERR_NOT_BURNER (err u205))
(define-constant ERR_TOKEN_PAUSED (err u206))

;; Data Variables
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var token-paused bool false)
(define-data-var total-supply uint u0)

;; Data Maps
(define-map authorized-minters principal bool)
(define-map authorized-burners principal bool)
(define-map token-balances principal uint)
(define-map allowances { owner: principal, spender: principal } uint)

;; Private Functions
(define-private (is-minter (account principal))
  (default-to false (map-get? authorized-minters account))
)

(define-private (is-burner (account principal))
  (default-to false (map-get? authorized-burners account))
)

;; Admin Functions
(define-public (set-token-uri (new-uri (string-utf8 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set token-uri (some new-uri))
    (ok true)
  )
)

(define-public (add-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-minters minter true)
    (ok true)
  )
)

(define-public (remove-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-delete authorized-minters minter)
    (ok true)
  )
)

(define-public (add-burner (burner principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-burners burner true)
    (ok true)
  )
)

(define-public (remove-burner (burner principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-delete authorized-burners burner)
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set token-paused (not (var-get token-paused)))
    (ok (var-get token-paused))
  )
)

;; Token Functions
(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (not (var-get token-paused)) ERR_TOKEN_PAUSED)
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-minter tx-sender)) ERR_NOT_MINTER)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (ft-mint? wrapped-asset amount recipient))
    (var-set total-supply (+ (var-get total-supply) amount))
    (ok true)
  )
)

(define-public (burn (amount uint) (owner principal))
  (begin
    (asserts! (not (var-get token-paused)) ERR_TOKEN_PAUSED)
    (asserts! (or (is-eq tx-sender owner) (is-burner tx-sender)) ERR_NOT_BURNER)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (ft-get-balance wrapped-asset owner) amount) ERR_INSUFFICIENT_BALANCE)
    (try! (ft-burn? wrapped-asset amount owner))
    (var-set total-supply (- (var-get total-supply) amount))
    (ok true)
  )
)

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (not (var-get token-paused)) ERR_TOKEN_PAUSED)
    (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (ft-transfer? wrapped-asset amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

(define-public (approve (spender principal) (amount uint))
  (begin
    (asserts! (not (var-get token-paused)) ERR_TOKEN_PAUSED)
    (map-set allowances { owner: tx-sender, spender: spender } amount)
    (ok true)
  )
)

(define-public (transfer-from (amount uint) (owner principal) (recipient principal) (memo (optional (buff 34))))
  (let (
    (current-allowance (default-to u0 (map-get? allowances { owner: owner, spender: tx-sender })))
  )
    (asserts! (not (var-get token-paused)) ERR_TOKEN_PAUSED)
    (asserts! (>= current-allowance amount) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (ft-transfer? wrapped-asset amount owner recipient))
    (map-set allowances { owner: owner, spender: tx-sender } (- current-allowance amount))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

;; Read-Only Functions (SIP-010 Compliance)
(define-read-only (get-name)
  (ok TOKEN_NAME)
)

(define-read-only (get-symbol)
  (ok TOKEN_SYMBOL)
)

(define-read-only (get-decimals)
  (ok TOKEN_DECIMALS)
)

(define-read-only (get-balance (account principal))
  (ok (ft-get-balance wrapped-asset account))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-token-uri)
  (ok (var-get token-uri))
)

(define-read-only (get-allowance (owner principal) (spender principal))
  (ok (default-to u0 (map-get? allowances { owner: owner, spender: spender })))
)

(define-read-only (is-paused)
  (ok (var-get token-paused))
)

(define-read-only (check-minter (account principal))
  (ok (is-minter account))
)

(define-read-only (check-burner (account principal))
  (ok (is-burner account))
)
