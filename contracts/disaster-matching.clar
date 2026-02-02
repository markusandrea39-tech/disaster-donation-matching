;; Disaster Donation Matching Smart Contract
;; Pairs NGO contributions with verified crisis zones for transparent aid distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-zone-inactive (err u106))
(define-constant err-emergency-paused (err u107))
(define-constant err-invalid-severity (err u108))
(define-constant err-already-exists (err u109))
(define-constant err-no-matching-available (err u110))
(define-constant err-invalid-ratio (err u111))

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var emergency-pause bool false)
(define-data-var global-matching-rate uint u100) ;; Percentage (100 = 1:1 matching)
(define-data-var total-zones-registered uint u0)
(define-data-var total-ngos-registered uint u0)
(define-data-var total-donations-processed uint u0)
(define-data-var total-matched-amount uint u0)

;; Data Maps
(define-map authorities principal bool)

(define-map disaster-zones
  { zone-id: uint }
  {
    authority: principal,
    location: (string-ascii 100),
    severity: uint,
    affected-population: uint,
    required-relief: uint,
    is-active: bool,
    registered-at: uint,
    total-received: uint
  }
)

(define-map ngos
  { ngo: principal }
  {
    registered-at: uint,
    total-donated: uint,
    zones-supported: uint,
    reputation-score: uint,
    is-verified: bool
  }
)

(define-map matching-pools
  { zone-id: uint }
  {
    total-pool: uint,
    allocated: uint,
    remaining: uint,
    last-updated: uint
  }
)

(define-map donations
  { donation-id: uint }
  {
    ngo: principal,
    zone-id: uint,
    amount: uint,
    matched-amount: uint,
    timestamp: uint,
    withdrawn: bool
  }
)

(define-map ngo-zone-donations
  { ngo: principal, zone-id: uint }
  { total-donated: uint, donation-count: uint }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authority (caller principal))
  (default-to false (map-get? authorities caller))
)

(define-private (calculate-match-amount (donation-amount uint))
  (let
    (
      (rate (var-get global-matching-rate))
      (matched (* donation-amount rate))
    )
    (/ matched u100)
  )
)

(define-private (validate-severity (severity uint))
  (and (>= severity u1) (<= severity u10))
)

;; Public Functions - Admin
(define-public (initialize-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-exists)
    (map-set authorities contract-owner true)
    (var-set contract-initialized true)
    (ok true)
  )
)

(define-public (add-authority (new-authority principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (not (var-get emergency-pause)) err-emergency-paused)
    (ok (map-set authorities new-authority true))
  )
)

(define-public (remove-authority (authority principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (not (is-eq authority contract-owner)) err-not-authorized)
    (ok (map-delete authorities authority))
  )
)

(define-public (update-matching-rate (new-rate uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-rate u300) err-invalid-ratio) ;; Max 3:1 matching
    (var-set global-matching-rate new-rate)
    (ok true)
  )
)

(define-public (toggle-emergency-pause)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set emergency-pause (not (var-get emergency-pause)))
    (ok (var-get emergency-pause))
  )
)

;; Public Functions - Disaster Zone Management
(define-public (register-disaster-zone 
    (zone-id uint)
    (location (string-ascii 100))
    (severity uint)
    (affected-population uint)
    (required-relief uint)
  )
  (begin
    (asserts! (is-authority tx-sender) err-not-authorized)
    (asserts! (not (var-get emergency-pause)) err-emergency-paused)
    (asserts! (validate-severity severity) err-invalid-severity)
    (asserts! (is-none (map-get? disaster-zones { zone-id: zone-id })) err-already-exists)
    
    (map-set disaster-zones
      { zone-id: zone-id }
      {
        authority: tx-sender,
        location: location,
        severity: severity,
        affected-population: affected-population,
        required-relief: required-relief,
        is-active: true,
        registered-at: burn-block-height,
        total-received: u0
      }
    )
    
    (map-set matching-pools
      { zone-id: zone-id }
      {
        total-pool: u0,
        allocated: u0,
        remaining: u0,
        last-updated: burn-block-height
      }
    )
    
    (var-set total-zones-registered (+ (var-get total-zones-registered) u1))
    (ok zone-id)
  )
)

(define-public (update-zone-status (zone-id uint) (active bool))
  (let
    (
      (zone (unwrap! (map-get? disaster-zones { zone-id: zone-id }) err-not-found))
    )
    (asserts! (is-authority tx-sender) err-not-authorized)
    (map-set disaster-zones
      { zone-id: zone-id }
      (merge zone { is-active: active })
    )
    (ok true)
  )
)

(define-public (update-zone-severity (zone-id uint) (new-severity uint))
  (let
    (
      (zone (unwrap! (map-get? disaster-zones { zone-id: zone-id }) err-not-found))
    )
    (asserts! (is-authority tx-sender) err-not-authorized)
    (asserts! (validate-severity new-severity) err-invalid-severity)
    (map-set disaster-zones
      { zone-id: zone-id }
      (merge zone { severity: new-severity })
    )
    (ok true)
  )
)

;; Public Functions - NGO Operations
(define-public (register-ngo)
  (begin
    (asserts! (not (var-get emergency-pause)) err-emergency-paused)
    (asserts! (is-none (map-get? ngos { ngo: tx-sender })) err-already-registered)
    
    (map-set ngos
      { ngo: tx-sender }
      {
        registered-at: burn-block-height,
        total-donated: u0,
        zones-supported: u0,
        reputation-score: u100,
        is-verified: false
      }
    )
    
    (var-set total-ngos-registered (+ (var-get total-ngos-registered) u1))
    (ok true)
  )
)

(define-public (donate-to-zone (zone-id uint) (amount uint))
  (let
    (
      (zone (unwrap! (map-get? disaster-zones { zone-id: zone-id }) err-not-found))
      (ngo-data (unwrap! (map-get? ngos { ngo: tx-sender }) err-not-found))
      (pool (unwrap! (map-get? matching-pools { zone-id: zone-id }) err-not-found))
      (matched-amount (calculate-match-amount amount))
      (donation-id (var-get total-donations-processed))
      (ngo-zone-data (default-to 
        { total-donated: u0, donation-count: u0 }
        (map-get? ngo-zone-donations { ngo: tx-sender, zone-id: zone-id })
      ))
    )
    (asserts! (not (var-get emergency-pause)) err-emergency-paused)
    (asserts! (get is-active zone) err-zone-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get remaining pool) matched-amount) err-no-matching-available)
    
    ;; Transfer donation from NGO
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record donation
    (map-set donations
      { donation-id: donation-id }
      {
        ngo: tx-sender,
        zone-id: zone-id,
        amount: amount,
        matched-amount: matched-amount,
        timestamp: burn-block-height,
        withdrawn: false
      }
    )
    
    ;; Update NGO stats
    (map-set ngos
      { ngo: tx-sender }
      (merge ngo-data 
        { 
          total-donated: (+ (get total-donated ngo-data) amount),
          zones-supported: (+ (get zones-supported ngo-data) u1)
        }
      )
    )
    
    ;; Update zone stats
    (map-set disaster-zones
      { zone-id: zone-id }
      (merge zone { total-received: (+ (get total-received zone) (+ amount matched-amount)) })
    )
    
    ;; Update pool
    (map-set matching-pools
      { zone-id: zone-id }
      (merge pool 
        {
          allocated: (+ (get allocated pool) matched-amount),
          remaining: (- (get remaining pool) matched-amount),
          last-updated: burn-block-height
        }
      )
    )
    
    ;; Update NGO-zone tracking
    (map-set ngo-zone-donations
      { ngo: tx-sender, zone-id: zone-id }
      {
        total-donated: (+ (get total-donated ngo-zone-data) amount),
        donation-count: (+ (get donation-count ngo-zone-data) u1)
      }
    )
    
    (var-set total-donations-processed (+ donation-id u1))
    (var-set total-matched-amount (+ (var-get total-matched-amount) matched-amount))
    
    (ok donation-id)
  )
)

(define-public (withdraw-matched-funds (donation-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
      (total-amount (+ (get amount donation) (get matched-amount donation)))
    )
    (asserts! (is-eq tx-sender (get ngo donation)) err-not-authorized)
    (asserts! (not (get withdrawn donation)) err-invalid-amount)
    (asserts! (> total-amount u0) err-invalid-amount)
    
    ;; Transfer combined funds to NGO
    (try! (as-contract (stx-transfer? total-amount tx-sender (get ngo donation))))
    
    ;; Mark as withdrawn
    (map-set donations
      { donation-id: donation-id }
      (merge donation { withdrawn: true })
    )
    
    (ok total-amount)
  )
)

;; Public Functions - Pool Management
(define-public (fund-matching-pool (amount uint))
  (begin
    (asserts! (not (var-get emergency-pause)) err-emergency-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer funds to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)

(define-public (allocate-pool-to-zone (zone-id uint) (amount uint))
  (let
    (
      (zone (unwrap! (map-get? disaster-zones { zone-id: zone-id }) err-not-found))
      (pool (unwrap! (map-get? matching-pools { zone-id: zone-id }) err-not-found))
    )
    (asserts! (is-authority tx-sender) err-not-authorized)
    (asserts! (not (var-get emergency-pause)) err-emergency-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set matching-pools
      { zone-id: zone-id }
      (merge pool 
        {
          total-pool: (+ (get total-pool pool) amount),
          remaining: (+ (get remaining pool) amount),
          last-updated: burn-block-height
        }
      )
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-disaster-zone (zone-id uint))
  (ok (map-get? disaster-zones { zone-id: zone-id }))
)

(define-read-only (get-ngo-info (ngo principal))
  (ok (map-get? ngos { ngo: ngo }))
)

(define-read-only (get-pool-balance (zone-id uint))
  (ok (map-get? matching-pools { zone-id: zone-id }))
)

(define-read-only (get-donation-record (donation-id uint))
  (ok (map-get? donations { donation-id: donation-id }))
)

(define-read-only (get-ngo-zone-stats (ngo principal) (zone-id uint))
  (ok (map-get? ngo-zone-donations { ngo: ngo, zone-id: zone-id }))
)

(define-read-only (is-zone-active (zone-id uint))
  (match (map-get? disaster-zones { zone-id: zone-id })
    zone (ok (get is-active zone))
    (ok false)
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-zones: (var-get total-zones-registered),
    total-ngos: (var-get total-ngos-registered),
    total-donations: (var-get total-donations-processed),
    total-matched: (var-get total-matched-amount),
    matching-rate: (var-get global-matching-rate),
    is-paused: (var-get emergency-pause)
  })
)

(define-read-only (check-authority (principal-to-check principal))
  (ok (is-authority principal-to-check))
)

(define-read-only (get-matching-rate)
  (ok (var-get global-matching-rate))
)

(define-read-only (is-contract-paused)
  (ok (var-get emergency-pause))
)

;; title: disaster-matching
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

