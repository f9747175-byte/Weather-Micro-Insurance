;; title: payout-engine
;; version: 1.0.0
;; summary: Claims Processing Contract for Weather Micro Insurance
;; description: Releases claims upon oracle-verified index triggers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-invalid-policy (err u202))
(define-constant err-policy-inactive (err u203))
(define-constant err-already-claimed (err u204))
(define-constant err-threshold-not-met (err u205))
(define-constant err-insufficient-balance (err u206))
(define-constant err-oracle-not-registered (err u207))
(define-constant err-stale-data (err u208))
(define-constant err-invalid-reading (err u209))
(define-constant err-payout-failed (err u210))

(define-constant max-data-age u144) ;; ~1 day in blocks (assuming 10 min blocks)

;; Data Variables
(define-data-var total-payouts uint u0)
(define-data-var total-claims-processed uint u0)
(define-data-var payout-pool-balance uint u0)
(define-data-var engine-paused bool false)

;; Data Maps
(define-map authorized-oracles
  { oracle: principal }
  { active: bool, reputation: uint }
)

(define-map weather-data
  { location-lat: int, location-lon: int, block-height: uint }
  {
    rainfall: uint,
    temp-min: int,
    temp-max: int,
    oracle: principal,
    timestamp: uint
  }
)

(define-map claims
  { policy-id: uint }
  {
    claimed: bool,
    payout-amount: uint,
    claim-block: uint,
    trigger-type: (string-ascii 20)
  }
)

(define-map policy-triggers
  { policy-id: uint }
  {
    rainfall-triggered: bool,
    temp-min-triggered: bool,
    temp-max-triggered: bool,
    last-check-block: uint
  }
)

;; Private Functions
(define-private (is-oracle-authorized (oracle principal))
  (match (map-get? authorized-oracles { oracle: oracle })
    oracle-data (get active oracle-data)
    false
  )
)

(define-private (is-data-fresh (data-block uint))
  (< (- stacks-block-height data-block) max-data-age)
)

(define-private (check-rainfall-trigger (policy-rainfall uint) (actual-rainfall uint))
  (>= actual-rainfall policy-rainfall)
)

(define-private (check-temp-min-trigger (policy-temp-min int) (actual-temp-min int))
  (<= actual-temp-min policy-temp-min)
)

(define-private (check-temp-max-trigger (policy-temp-max int) (actual-temp-max int))
  (>= actual-temp-max policy-temp-max)
)

(define-private (calculate-payout-amount (coverage uint) (trigger-count uint))
  ;; Base payout is coverage amount, can be adjusted based on multiple triggers
  (if (> trigger-count u1)
    coverage
    coverage
  )
)

(define-private (update-trigger-status 
  (policy-id uint)
  (rainfall-trigger bool)
  (temp-min-trigger bool)
  (temp-max-trigger bool)
)
  (map-set policy-triggers
    { policy-id: policy-id }
    {
      rainfall-triggered: rainfall-trigger,
      temp-min-triggered: temp-min-trigger,
      temp-max-triggered: temp-max-trigger,
      last-check-block: stacks-block-height
    }
  )
)

;; Public Functions
(define-public (register-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles
      { oracle: oracle }
      { active: true, reputation: u100 }
    )
    (ok true)
  )
)

(define-public (deactivate-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles
      { oracle: oracle }
      { active: false, reputation: u0 }
    )
    (ok true)
  )
)

(define-public (submit-weather-data
  (location-lat int)
  (location-lon int)
  (rainfall uint)
  (temp-min int)
  (temp-max int)
)
  (begin
    (asserts! (is-oracle-authorized tx-sender) err-oracle-not-registered)
    (asserts! (<= temp-min temp-max) err-invalid-reading)
    
    (map-set weather-data
      { location-lat: location-lat, location-lon: location-lon, block-height: stacks-block-height }
      {
        rainfall: rainfall,
        temp-min: temp-min,
        temp-max: temp-max,
        oracle: tx-sender,
        timestamp: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (process-claim
  (policy-id uint)
  (location-lat int)
  (location-lon int)
  (policy-rainfall-threshold uint)
  (policy-temp-min-threshold int)
  (policy-temp-max-threshold int)
  (policy-holder principal)
  (coverage-amount uint)
)
  (let
    (
      (weather (unwrap! 
        (map-get? weather-data { location-lat: location-lat, location-lon: location-lon, block-height: stacks-block-height })
        err-invalid-reading
      ))
      (existing-claim (map-get? claims { policy-id: policy-id }))
      (rainfall-triggered (check-rainfall-trigger policy-rainfall-threshold (get rainfall weather)))
      (temp-min-triggered (check-temp-min-trigger policy-temp-min-threshold (get temp-min weather)))
      (temp-max-triggered (check-temp-max-trigger policy-temp-max-threshold (get temp-max weather)))
      (any-trigger (or rainfall-triggered (or temp-min-triggered temp-max-triggered)))
      (trigger-count (+ (if rainfall-triggered u1 u0) (+ (if temp-min-triggered u1 u0) (if temp-max-triggered u1 u0))))
      (payout-amount (calculate-payout-amount coverage-amount trigger-count))
      (trigger-type (if rainfall-triggered "rainfall" (if temp-min-triggered "temp-min" "temp-max")))
    )
    ;; Validations
    (asserts! (not (var-get engine-paused)) err-owner-only)
    (asserts! (is-none existing-claim) err-already-claimed)
    (asserts! any-trigger err-threshold-not-met)
    (asserts! (is-data-fresh (get timestamp weather)) err-stale-data)
    
    ;; Transfer payout
    (try! (as-contract (stx-transfer? payout-amount tx-sender policy-holder)))
    
    ;; Record claim
    (map-set claims
      { policy-id: policy-id }
      {
        claimed: true,
        payout-amount: payout-amount,
        claim-block: stacks-block-height,
        trigger-type: trigger-type
      }
    )
    
    ;; Update trigger status
    (update-trigger-status policy-id rainfall-triggered temp-min-triggered temp-max-triggered)
    
    ;; Update statistics
    (var-set total-payouts (+ (var-get total-payouts) payout-amount))
    (var-set total-claims-processed (+ (var-get total-claims-processed) u1))
    
    (ok payout-amount)
  )
)

(define-public (fund-payout-pool (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set payout-pool-balance (+ (var-get payout-pool-balance) amount))
    (ok true)
  )
)

(define-public (toggle-engine-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set engine-paused (not (var-get engine-paused)))
    (ok (var-get engine-paused))
  )
)

;; Read-Only Functions
(define-read-only (get-weather-data (lat int) (lon int) (block uint))
  (map-get? weather-data { location-lat: lat, location-lon: lon, block-height: block })
)

(define-read-only (get-claim-info (policy-id uint))
  (map-get? claims { policy-id: policy-id })
)

(define-read-only (get-policy-triggers (policy-id uint))
  (map-get? policy-triggers { policy-id: policy-id })
)

(define-read-only (is-oracle-active (oracle principal))
  (match (map-get? authorized-oracles { oracle: oracle })
    oracle-data (get active oracle-data)
    false
  )
)

(define-read-only (get-total-payouts)
  (var-get total-payouts)
)

(define-read-only (get-total-claims-processed)
  (var-get total-claims-processed)
)

(define-read-only (get-payout-pool-balance)
  (var-get payout-pool-balance)
)

(define-read-only (has-policy-claimed (policy-id uint))
  (match (map-get? claims { policy-id: policy-id })
    claim (get claimed claim)
    false
  )
)

(define-read-only (get-engine-status)
  {
    paused: (var-get engine-paused),
    total-payouts: (var-get total-payouts),
    claims-processed: (var-get total-claims-processed),
    pool-balance: (var-get payout-pool-balance)
  }
)

