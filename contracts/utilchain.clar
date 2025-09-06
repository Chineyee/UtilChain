;; UtilChain - Utility Token with Usage Tracking
;; A comprehensive utility token contract built for the Stacks ecosystem

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-service-not-found (err u104))
(define-constant err-service-inactive (err u105))
(define-constant err-unauthorized (err u106))

;; Token Configuration
(define-fungible-token utilchain-token)

;; Data Variables
(define-data-var token-name (string-ascii 32) "UtilChain")
(define-data-var token-symbol (string-ascii 10) "UTIL")
(define-data-var token-decimals uint u6)
(define-data-var total-supply uint u0)
(define-data-var service-counter uint u0)

;; Service Data Maps
(define-map services 
  { service-id: uint }
  { 
    name: (string-ascii 64),
    cost-per-use: uint,
    is-active: bool,
    total-uses: uint,
    created-by: principal
  }
)

;; Usage Tracking Maps
(define-map user-usage
  { user: principal, service-id: uint }
  { total-uses: uint, total-spent: uint, last-used: uint }
)

(define-map global-usage-stats
  { service-id: uint }
  { total-revenue: uint, unique-users: uint }
)

(define-map user-service-history
  { user: principal }
  { services-used: (list 100 uint) }
)

;; Authorization Maps
(define-map authorized-services
  { service-id: uint, user: principal }
  { authorized: bool, expires-at: uint }
)

;; SIP-010 Token Standard Functions

(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
  (begin
    (asserts! (or (is-eq from tx-sender) (is-eq from contract-caller)) err-not-token-owner)
    (asserts! (> amount u0) err-invalid-amount)
    (ft-transfer? utilchain-token amount from to)
  )
)

(define-read-only (get-name)
  (ok (var-get token-name))
)

(define-read-only (get-symbol)
  (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
  (ok (var-get token-decimals))
)

(define-read-only (get-balance (who principal))
  (ok (ft-get-balance utilchain-token who))
)

(define-read-only (get-total-supply)
  (ok (ft-get-supply utilchain-token))
)

(define-read-only (get-token-uri)
  (ok none)
)

;; Administrative Functions

(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (ft-mint? utilchain-token amount recipient)
  )
)

(define-public (burn (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (ft-burn? utilchain-token amount tx-sender)
  )
)

;; Service Management Functions

(define-public (create-service (name (string-ascii 64)) (cost-per-use uint))
  (let
    (
      (new-service-id (+ (var-get service-counter) u1))
    )
    (asserts! (> cost-per-use u0) err-invalid-amount)
    (map-set services 
      { service-id: new-service-id }
      {
        name: name,
        cost-per-use: cost-per-use,
        is-active: true,
        total-uses: u0,
        created-by: tx-sender
      }
    )
    (var-set service-counter new-service-id)
    (map-set global-usage-stats
      { service-id: new-service-id }
      { total-revenue: u0, unique-users: u0 }
    )
    (ok new-service-id)
  )
)

(define-public (update-service-status (service-id uint) (is-active bool))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get created-by service))
    ) err-unauthorized)
    (map-set services 
      { service-id: service-id }
      (merge service { is-active: is-active })
    )
    (ok true)
  )
)

(define-public (update-service-cost (service-id uint) (new-cost uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get created-by service))
    ) err-unauthorized)
    (asserts! (> new-cost u0) err-invalid-amount)
    (map-set services 
      { service-id: service-id }
      (merge service { cost-per-use: new-cost })
    )
    (ok true)
  )
)

;; Usage Functions

(define-public (use-service (service-id uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
      (user-balance (ft-get-balance utilchain-token tx-sender))
      (cost (get cost-per-use service))
      (current-usage (default-to { total-uses: u0, total-spent: u0, last-used: u0 } 
        (map-get? user-usage { user: tx-sender, service-id: service-id })))
      (global-stats (default-to { total-revenue: u0, unique-users: u0 }
        (map-get? global-usage-stats { service-id: service-id })))
      (is-new-user (is-eq (get total-uses current-usage) u0))
      (current-block-height block-height)
    )
    
    (asserts! (get is-active service) err-service-inactive)
    (asserts! (>= user-balance cost) err-insufficient-balance)
    
    ;; Transfer tokens from user to service creator
    (try! (ft-transfer? utilchain-token cost tx-sender (get created-by service)))
    
    ;; Update service total uses
    (map-set services
      { service-id: service-id }
      (merge service { total-uses: (+ (get total-uses service) u1) })
    )
    
    ;; Update user usage
    (map-set user-usage
      { user: tx-sender, service-id: service-id }
      {
        total-uses: (+ (get total-uses current-usage) u1),
        total-spent: (+ (get total-spent current-usage) cost),
        last-used: current-block-height
      }
    )
    
    ;; Update global usage stats
    (map-set global-usage-stats
      { service-id: service-id }
      {
        total-revenue: (+ (get total-revenue global-stats) cost),
        unique-users: (if is-new-user 
          (+ (get unique-users global-stats) u1)
          (get unique-users global-stats)
        )
      }
    )
    
    ;; Update user service history
    (let
      (
        (user-history (default-to { services-used: (list) } 
          (map-get? user-service-history { user: tx-sender })))
        (current-services (get services-used user-history))
      )
      (if (is-none (index-of current-services service-id))
        (map-set user-service-history
          { user: tx-sender }
          { services-used: (unwrap! (as-max-len? (append current-services service-id) u100) err-invalid-amount) }
        )
        true
      )
    )
    
    (ok { service-used: service-id, cost-paid: cost, block-height: current-block-height })
  )
)

;; Authorization Functions

(define-public (authorize-service-access (service-id uint) (user principal) (duration uint))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
      (expires-at (+ block-height duration))
    )
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get created-by service))
    ) err-unauthorized)
    
    (map-set authorized-services
      { service-id: service-id, user: user }
      { authorized: true, expires-at: expires-at }
    )
    (ok expires-at)
  )
)

(define-public (revoke-service-access (service-id uint) (user principal))
  (let
    (
      (service (unwrap! (map-get? services { service-id: service-id }) err-service-not-found))
    )
    (asserts! (> service-id u0) err-invalid-amount)
    (asserts! (not (is-eq user 'SP000000000000000000002Q6VF78)) err-invalid-amount)
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get created-by service))
    ) err-unauthorized)
    
    (map-set authorized-services
      { service-id: service-id, user: user }
      { authorized: false, expires-at: u0 }
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-user-usage (user principal) (service-id uint))
  (map-get? user-usage { user: user, service-id: service-id })
)

(define-read-only (get-global-usage-stats (service-id uint))
  (map-get? global-usage-stats { service-id: service-id })
)

(define-read-only (get-user-service-history (user principal))
  (map-get? user-service-history { user: user })
)

(define-read-only (is-user-authorized (service-id uint) (user principal))
  (match (map-get? authorized-services { service-id: service-id, user: user })
    auth-data (and (get authorized auth-data) (> (get expires-at auth-data) block-height))
    false
  )
)

(define-read-only (get-service-count)
  (var-get service-counter)
)

(define-read-only (get-contract-owner)
  contract-owner
)