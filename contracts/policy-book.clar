;; title: policy-book
;; version: 1.0.0
;; summary: Policy Management Contract for Weather Micro Insurance
;; description: Creates policies with premiums, coverage, and locations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-premium (err u102))
(define-constant err-invalid-coverage (err u103))
(define-constant err-policy-exists (err u104))
(define-constant err-policy-expired (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-policy-inactive (err u107))
(define-constant err-invalid-location (err u108))
(define-constant err-invalid-duration (err u109))

(define-constant min-premium u1000000) ;; 1 STX minimum premium
(define-constant min-coverage u5000000) ;; 5 STX minimum coverage
(define-constant max-coverage u1000000000) ;; 1000 STX maximum coverage
(define-constant min-duration u2592000) ;; 30 days in seconds
(define-constant max-duration u31536000) ;; 365 days in seconds

;; Data Variables
(define-data-var policy-counter uint u0)
(define-data-var total-premium-collected uint u0)
(define-data-var total-active-policies uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map policies
  { policy-id: uint }
  {
    holder: principal,
    premium: uint,
    coverage: uint,
    location-lat: int,
    location-lon: int,
    start-block: uint,
    end-block: uint,
    rainfall-threshold: uint,
    temp-min-threshold: int,
    temp-max-threshold: int,
    active: bool,
    claimed: bool
  }
)

(define-map user-policies
  { holder: principal }
  { policy-ids: (list 100 uint) }
)

(define-map location-policies
  { location-lat: int, location-lon: int }
  { count: uint }
)

;; Private Functions
(define-private (is-valid-location (lat int) (lon int))
  (and 
    (>= lat -90000000) ;; -90 degrees in micro-degrees
    (<= lat 90000000)  ;; 90 degrees in micro-degrees
    (>= lon -180000000) ;; -180 degrees in micro-degrees
    (<= lon 180000000)  ;; 180 degrees in micro-degrees
  )
)

(define-private (is-valid-duration (duration uint))
  (and (>= duration min-duration) (<= duration max-duration))
)

(define-private (calculate-end-block (start-block uint) (duration uint))
  (+ start-block duration)
)

(define-private (add-policy-to-user (holder principal) (policy-id uint))
  (let
    (
      (current-policies (default-to { policy-ids: (list) } (map-get? user-policies { holder: holder })))
      (updated-list (unwrap-panic (as-max-len? (append (get policy-ids current-policies) policy-id) u100)))
    )
    (map-set user-policies { holder: holder } { policy-ids: updated-list })
    true
  )
)

(define-private (increment-location-count (lat int) (lon int))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? location-policies { location-lat: lat, location-lon: lon })))
    )
    (map-set location-policies 
      { location-lat: lat, location-lon: lon } 
      { count: (+ (get count current-count) u1) }
    )
    true
  )
)

;; Public Functions
(define-public (create-policy 
  (premium uint)
  (coverage uint)
  (location-lat int)
  (location-lon int)
  (duration uint)
  (rainfall-threshold uint)
  (temp-min-threshold int)
  (temp-max-threshold int)
)
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (start-block stacks-block-height)
      (end-block (calculate-end-block start-block duration))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) err-owner-only)
    (asserts! (>= premium min-premium) err-invalid-premium)
    (asserts! (>= coverage min-coverage) err-invalid-coverage)
    (asserts! (<= coverage max-coverage) err-invalid-coverage)
    (asserts! (is-valid-location location-lat location-lon) err-invalid-location)
    (asserts! (is-valid-duration duration) err-invalid-duration)
    (asserts! (<= temp-min-threshold temp-max-threshold) err-invalid-coverage)
    
    ;; Transfer premium payment
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    
    ;; Create policy
    (map-set policies
      { policy-id: policy-id }
      {
        holder: tx-sender,
        premium: premium,
        coverage: coverage,
        location-lat: location-lat,
        location-lon: location-lon,
        start-block: start-block,
        end-block: end-block,
        rainfall-threshold: rainfall-threshold,
        temp-min-threshold: temp-min-threshold,
        temp-max-threshold: temp-max-threshold,
        active: true,
        claimed: false
      }
    )
    
    ;; Update tracking
    (var-set policy-counter policy-id)
    (var-set total-premium-collected (+ (var-get total-premium-collected) premium))
    (var-set total-active-policies (+ (var-get total-active-policies) u1))
    (add-policy-to-user tx-sender policy-id)
    (increment-location-count location-lat location-lon)
    
    (ok policy-id)
  )
)

(define-public (deactivate-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get holder policy)) err-owner-only)
    (asserts! (get active policy) err-policy-inactive)
    
    (map-set policies
      { policy-id: policy-id }
      (merge policy { active: false })
    )
    
    (var-set total-active-policies (- (var-get total-active-policies) u1))
    (ok true)
  )
)

(define-public (mark-policy-claimed (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-not-found))
    )
    ;; Only contract itself can mark as claimed (called by payout-engine)
    (asserts! (is-eq contract-caller (as-contract tx-sender)) err-owner-only)
    (asserts! (get active policy) err-policy-inactive)
    
    (map-set policies
      { policy-id: policy-id }
      (merge policy { claimed: true, active: false })
    )
    
    (var-set total-active-policies (- (var-get total-active-policies) u1))
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-Only Functions
(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-user-policies (holder principal))
  (default-to { policy-ids: (list) } (map-get? user-policies { holder: holder }))
)

(define-read-only (get-location-policy-count (lat int) (lon int))
  (default-to { count: u0 } (map-get? location-policies { location-lat: lat, location-lon: lon }))
)

(define-read-only (get-policy-counter)
  (var-get policy-counter)
)

(define-read-only (get-total-premium-collected)
  (var-get total-premium-collected)
)

(define-read-only (get-total-active-policies)
  (var-get total-active-policies)
)

(define-read-only (is-policy-active (policy-id uint))
  (match (map-get? policies { policy-id: policy-id })
    policy (and (get active policy) (<= stacks-block-height (get end-block policy)))
    false
  )
)

(define-read-only (is-policy-expired (policy-id uint))
  (match (map-get? policies { policy-id: policy-id })
    policy (> stacks-block-height (get end-block policy))
    true
  )
)

(define-read-only (get-contract-status)
  {
    paused: (var-get contract-paused),
    total-policies: (var-get policy-counter),
    active-policies: (var-get total-active-policies),
    total-premium: (var-get total-premium-collected)
  }
)

