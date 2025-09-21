
;; title: DeFiReputation
;; version: 1.0.0
;; summary: Address reputation system for DeFi protocol interaction scoring and risk assessment
;; description: This contract tracks and manages reputation scores for addresses based on their DeFi interactions,
;;              providing risk assessment capabilities for protocol participants.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_INVALID_SCORE (err u101))
(define-constant ERR_ADDRESS_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u103))
(define-constant ERR_INVALID_CATEGORY (err u104))

;; Score categories
(define-constant CATEGORY_LENDING u1)
(define-constant CATEGORY_DEX u2)
(define-constant CATEGORY_YIELD_FARMING u3)
(define-constant CATEGORY_LIQUIDITY_PROVISION u4)
(define-constant CATEGORY_GOVERNANCE u5)

;; Risk levels
(define-constant RISK_VERY_LOW u1)
(define-constant RISK_LOW u2)
(define-constant RISK_MEDIUM u3)
(define-constant RISK_HIGH u4)
(define-constant RISK_VERY_HIGH u5)

;; data vars
;;
(define-data-var contract-enabled bool true)
(define-data-var total-addresses uint u0)

;; data maps
;;
;; Main reputation data for each address
(define-map reputation-scores
  principal
  {
    overall-score: uint,
    lending-score: uint,
    dex-score: uint,
    yield-farming-score: uint,
    liquidity-provision-score: uint,
    governance-score: uint,
    risk-level: uint,
    total-interactions: uint,
    last-updated: uint,
    is-verified: bool
  }
)

;; Authorized addresses that can update reputation scores
(define-map authorized-updaters principal bool)

;; Protocol interaction history
(define-map interaction-history
  { address: principal, interaction-id: uint }
  {
    protocol-name: (string-ascii 50),
    category: uint,
    score-impact: int,
    timestamp: uint,
    details: (string-ascii 200)
  }
)

;; Interaction counter for each address
(define-map interaction-counters principal uint)

;; public functions
;;

;; Initialize or update reputation score for an address
(define-public (update-reputation-score
  (target-address principal)
  (category uint)
  (score-change int)
  (protocol-name (string-ascii 50))
  (details (string-ascii 200))
)
  (let (
    (caller tx-sender)
    (current-reputation (default-to
      {
        overall-score: u500,
        lending-score: u500,
        dex-score: u500,
        yield-farming-score: u500,
        liquidity-provision-score: u500,
        governance-score: u500,
        risk-level: RISK_MEDIUM,
        total-interactions: u0,
        last-updated: block-height,
        is-verified: false
      }
      (map-get? reputation-scores target-address)
    ))
    (interaction-count (default-to u0 (map-get? interaction-counters target-address)))
  )
    ;; Check if caller is authorized
    (asserts! (or (is-eq caller CONTRACT_OWNER)
                  (default-to false (map-get? authorized-updaters caller)))
              ERR_INSUFFICIENT_PERMISSIONS)

    ;; Validate category
    (asserts! (and (>= category u1) (<= category u5)) ERR_INVALID_CATEGORY)

    ;; Check if contract is enabled
    (asserts! (var-get contract-enabled) (err u110))

    ;; Update the specific category score and overall score
    (let (
      (updated-reputation (update-category-score current-reputation category score-change))
      (new-interaction-id (+ interaction-count u1))
    )
      ;; Store the interaction history
      (map-set interaction-history
        { address: target-address, interaction-id: new-interaction-id }
        {
          protocol-name: protocol-name,
          category: category,
          score-impact: score-change,
          timestamp: block-height,
          details: details
        }
      )

      ;; Update interaction counter
      (map-set interaction-counters target-address new-interaction-id)

      ;; Update reputation scores
      (map-set reputation-scores target-address updated-reputation)

      ;; Update total addresses count if this is a new address
      (if (is-eq (get total-interactions current-reputation) u0)
        (var-set total-addresses (+ (var-get total-addresses) u1))
        true
      )

      (ok updated-reputation)
    )
  )
)

;; Add or remove authorized updaters (only owner)
(define-public (set-authorized-updater (updater principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (ok (map-set authorized-updaters updater authorized))
  )
)

;; Verify an address (only owner or authorized updaters)
(define-public (verify-address (target-address principal))
  (let (
    (caller tx-sender)
    (current-reputation (unwrap! (map-get? reputation-scores target-address) ERR_ADDRESS_NOT_FOUND))
  )
    ;; Check if caller is authorized
    (asserts! (or (is-eq caller CONTRACT_OWNER)
                  (default-to false (map-get? authorized-updaters caller)))
              ERR_INSUFFICIENT_PERMISSIONS)

    (ok (map-set reputation-scores target-address (merge current-reputation { is-verified: true })))
  )
)

;; Toggle contract enabled state (only owner)
(define-public (toggle-contract-state)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (ok (var-set contract-enabled (not (var-get contract-enabled))))
  )
)

;; read only functions
;;

;; Get reputation score for an address
(define-read-only (get-reputation-score (address principal))
  (map-get? reputation-scores address)
)

;; Get risk assessment for an address
(define-read-only (get-risk-assessment (address principal))
  (match (map-get? reputation-scores address)
    reputation (ok {
      risk-level: (get risk-level reputation),
      overall-score: (get overall-score reputation),
      is-verified: (get is-verified reputation),
      recommendation: (assess-risk-recommendation (get risk-level reputation) (get is-verified reputation))
    })
    ERR_ADDRESS_NOT_FOUND
  )
)

;; Get interaction history for an address
(define-read-only (get-interaction-history (address principal) (interaction-id uint))
  (map-get? interaction-history { address: address, interaction-id: interaction-id })
)

;; Get total interaction count for an address
(define-read-only (get-interaction-count (address principal))
  (default-to u0 (map-get? interaction-counters address))
)

;; Check if an address is authorized to update scores
(define-read-only (is-authorized-updater (address principal))
  (default-to false (map-get? authorized-updaters address))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-addresses: (var-get total-addresses),
    contract-enabled: (var-get contract-enabled),
    owner: CONTRACT_OWNER
  }
)

;; Get category-specific score for an address
(define-read-only (get-category-score (address principal) (category uint))
  (match (map-get? reputation-scores address)
    reputation (ok (get-score-by-category reputation category))
    ERR_ADDRESS_NOT_FOUND
  )
)

;; private functions
;;

;; Update category score and recalculate overall score and risk level
(define-private (update-category-score (reputation { overall-score: uint, lending-score: uint, dex-score: uint, yield-farming-score: uint, liquidity-provision-score: uint, governance-score: uint, risk-level: uint, total-interactions: uint, last-updated: uint, is-verified: bool }) (category uint) (score-change int))
  (let (
    (updated-category-score (apply-score-change reputation category score-change))
    (new-overall-score (calculate-overall-score updated-category-score))
    (new-risk-level (calculate-risk-level new-overall-score))
  )
    (merge updated-category-score {
      overall-score: new-overall-score,
      risk-level: new-risk-level,
      total-interactions: (+ (get total-interactions reputation) u1),
      last-updated: block-height
    })
  )
)

;; Apply score change to specific category
(define-private (apply-score-change (reputation { overall-score: uint, lending-score: uint, dex-score: uint, yield-farming-score: uint, liquidity-provision-score: uint, governance-score: uint, risk-level: uint, total-interactions: uint, last-updated: uint, is-verified: bool }) (category uint) (score-change int))
  (if (is-eq category CATEGORY_LENDING)
    (merge reputation { lending-score: (bound-score (get lending-score reputation) score-change) })
    (if (is-eq category CATEGORY_DEX)
      (merge reputation { dex-score: (bound-score (get dex-score reputation) score-change) })
      (if (is-eq category CATEGORY_YIELD_FARMING)
        (merge reputation { yield-farming-score: (bound-score (get yield-farming-score reputation) score-change) })
        (if (is-eq category CATEGORY_LIQUIDITY_PROVISION)
          (merge reputation { liquidity-provision-score: (bound-score (get liquidity-provision-score reputation) score-change) })
          (if (is-eq category CATEGORY_GOVERNANCE)
            (merge reputation { governance-score: (bound-score (get governance-score reputation) score-change) })
            reputation
          )
        )
      )
    )
  )
)

;; Calculate overall score as weighted average of category scores
(define-private (calculate-overall-score (reputation { overall-score: uint, lending-score: uint, dex-score: uint, yield-farming-score: uint, liquidity-provision-score: uint, governance-score: uint, risk-level: uint, total-interactions: uint, last-updated: uint, is-verified: bool }))
  (/ (+ (* (get lending-score reputation) u20)
        (* (get dex-score reputation) u25)
        (* (get yield-farming-score reputation) u20)
        (* (get liquidity-provision-score reputation) u25)
        (* (get governance-score reputation) u10))
     u100)
)

;; Calculate risk level based on overall score
(define-private (calculate-risk-level (overall-score uint))
  (if (>= overall-score u800)
    RISK_VERY_LOW
    (if (>= overall-score u600)
      RISK_LOW
      (if (>= overall-score u400)
        RISK_MEDIUM
        (if (>= overall-score u200)
          RISK_HIGH
          RISK_VERY_HIGH
        )
      )
    )
  )
)

;; Bound score within 0-1000 range
(define-private (bound-score (current-score uint) (change int))
  (if (< change 0)
    (if (>= current-score (to-uint (- 0 change)))
      (- current-score (to-uint (- 0 change)))
      u0
    )
    (let ((new-score (+ current-score (to-uint change))))
      (if (<= new-score u1000)
        new-score
        u1000
      )
    )
  )
)

;; Get score by category
(define-private (get-score-by-category (reputation { overall-score: uint, lending-score: uint, dex-score: uint, yield-farming-score: uint, liquidity-provision-score: uint, governance-score: uint, risk-level: uint, total-interactions: uint, last-updated: uint, is-verified: bool }) (category uint))
  (if (is-eq category CATEGORY_LENDING)
    (get lending-score reputation)
    (if (is-eq category CATEGORY_DEX)
      (get dex-score reputation)
      (if (is-eq category CATEGORY_YIELD_FARMING)
        (get yield-farming-score reputation)
        (if (is-eq category CATEGORY_LIQUIDITY_PROVISION)
          (get liquidity-provision-score reputation)
          (if (is-eq category CATEGORY_GOVERNANCE)
            (get governance-score reputation)
            u0
          )
        )
      )
    )
  )
)

;; Assess risk recommendation based on risk level and verification status
(define-private (assess-risk-recommendation (risk-level uint) (is-verified bool))
  (if is-verified
    (if (is-eq risk-level RISK_VERY_LOW)
      "APPROVED: Verified address with excellent reputation"
      (if (is-eq risk-level RISK_LOW)
        "APPROVED: Verified address with good reputation"
        (if (is-eq risk-level RISK_MEDIUM)
          "CAUTION: Verified address with moderate reputation"
          (if (is-eq risk-level RISK_HIGH)
            "WARNING: Verified address with poor reputation"
            "BLOCKED: Verified address with very poor reputation"
          )
        )
      )
    )
    (if (is-eq risk-level RISK_VERY_LOW)
      "APPROVED: Unverified address with excellent reputation"
      (if (is-eq risk-level RISK_LOW)
        "CAUTION: Unverified address with good reputation"
        (if (is-eq risk-level RISK_MEDIUM)
          "WARNING: Unverified address with moderate reputation"
          "BLOCKED: Unverified address with poor reputation"
        )
      )
    )
  )
)
