;; title: PadSuccess
;; version: 1.0.0
;; summary: Launchpad Operator Reputation Tracking System
;; description: Tracks the success rate of token launchpad operators and issues
;;              corresponding reputation tokens for performance assessment.

;; traits
;;

;; token definitions
;; Reputation token - fungible token representing operator performance
(define-fungible-token reputation-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-OPERATOR-NOT-FOUND (err u101))
(define-constant ERR-OPERATOR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-SUCCESS-RATE (err u103))
(define-constant ERR-LAUNCH-NOT-FOUND (err u104))
(define-constant ERR-LAUNCH-ALREADY-FINALIZED (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))

;; Reputation tier thresholds (based on success rate percentage)
(define-constant TIER-BRONZE u25)
(define-constant TIER-SILVER u50)
(define-constant TIER-GOLD u75)
(define-constant TIER-PLATINUM u90)

;; Reputation token rewards per tier
(define-constant REWARD-BRONZE u10)
(define-constant REWARD-SILVER u25)
(define-constant REWARD-GOLD u50)
(define-constant REWARD-PLATINUM u100)

;; data vars
(define-data-var total-operators uint u0)
(define-data-var total-launches uint u0)

;; data maps
;; Operator profile storing their launch statistics
(define-map operators
    principal
    {
        total-launches: uint,
        successful-launches: uint,
        failed-launches: uint,
        reputation-score: uint,
        registered-at: uint,
        is-active: bool
    }
)

;; Individual launch records
(define-map launches
    uint
    {
        operator: principal,
        token-name: (string-ascii 64),
        created-at: uint,
        finalized: bool,
        success: bool
    }
)

;; Mapping operator to their launch IDs
(define-map operator-launches
    { operator: principal, index: uint }
    uint
)

;; Track number of launches per operator
(define-map operator-launch-count
    principal
    uint
)

;; public functions

;; Register a new launchpad operator
(define-public (register-operator)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? operators caller)) ERR-OPERATOR-ALREADY-EXISTS)
        (map-set operators caller
            {
                total-launches: u0,
                successful-launches: u0,
                failed-launches: u0,
                reputation-score: u0,
                registered-at: stacks-block-height,
                is-active: true
            }
        )
        (map-set operator-launch-count caller u0)
        (var-set total-operators (+ (var-get total-operators) u1))
        (ok true)
    )
)

;; Create a new token launch
(define-public (create-launch (token-name (string-ascii 64)))
    (let
        (
            (caller tx-sender)
            (operator-data (unwrap! (map-get? operators caller) ERR-OPERATOR-NOT-FOUND))
            (launch-id (var-get total-launches))
            (operator-count (default-to u0 (map-get? operator-launch-count caller)))
        )
        (asserts! (get is-active operator-data) ERR-NOT-AUTHORIZED)

        ;; Create launch record
        (map-set launches launch-id
            {
                operator: caller,
                token-name: token-name,
                created-at: stacks-block-height,
                finalized: false,
                success: false
            }
        )

        ;; Update operator launch tracking
        (map-set operator-launches { operator: caller, index: operator-count } launch-id)
        (map-set operator-launch-count caller (+ operator-count u1))

        ;; Update operator stats
        (map-set operators caller
            (merge operator-data { total-launches: (+ (get total-launches operator-data) u1) })
        )

        (var-set total-launches (+ launch-id u1))
        (ok launch-id)
    )
)

;; Finalize a launch with success/failure outcome (only contract owner or operator can finalize)
(define-public (finalize-launch (launch-id uint) (was-successful bool))
    (let
        (
            (caller tx-sender)
            (launch-data (unwrap! (map-get? launches launch-id) ERR-LAUNCH-NOT-FOUND))
            (operator (get operator launch-data))
            (operator-data (unwrap! (map-get? operators operator) ERR-OPERATOR-NOT-FOUND))
        )
        ;; Only contract owner or the operator can finalize
        (asserts! (or (is-eq caller CONTRACT-OWNER) (is-eq caller operator)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get finalized launch-data)) ERR-LAUNCH-ALREADY-FINALIZED)

        ;; Update launch record
        (map-set launches launch-id
            (merge launch-data { finalized: true, success: was-successful })
        )

        ;; Update operator statistics
        (if was-successful
            (begin
                (map-set operators operator
                    (merge operator-data
                        { successful-launches: (+ (get successful-launches operator-data) u1) }
                    )
                )
                ;; Award reputation tokens based on updated success rate
                (try! (award-reputation-tokens operator))
            )
            (map-set operators operator
                (merge operator-data
                    { failed-launches: (+ (get failed-launches operator-data) u1) }
                )
            )
        )

        (ok true)
    )
)

;; Deactivate an operator (only contract owner)
(define-public (deactivate-operator (operator principal))
    (let
        (
            (operator-data (unwrap! (map-get? operators operator) ERR-OPERATOR-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set operators operator
            (merge operator-data { is-active: false })
        )
        (ok true)
    )
)

;; Reactivate an operator (only contract owner)
(define-public (reactivate-operator (operator principal))
    (let
        (
            (operator-data (unwrap! (map-get? operators operator) ERR-OPERATOR-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set operators operator
            (merge operator-data { is-active: true })
        )
        (ok true)
    )
)

;; Transfer reputation tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? reputation-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; read only functions

;; Get operator profile
(define-read-only (get-operator (operator principal))
    (map-get? operators operator)
)

;; Get launch details
(define-read-only (get-launch (launch-id uint))
    (map-get? launches launch-id)
)

;; Calculate success rate for an operator (returns percentage 0-100)
(define-read-only (get-success-rate (operator principal))
    (match (map-get? operators operator)
        operator-data
            (let
                (
                    (total (get total-launches operator-data))
                    (successful (get successful-launches operator-data))
                )
                (if (is-eq total u0)
                    (ok u0)
                    (ok (/ (* successful u100) total))
                )
            )
        ERR-OPERATOR-NOT-FOUND
    )
)

;; Get reputation tier based on success rate
(define-read-only (get-reputation-tier (operator principal))
    (match (get-success-rate operator)
        success-rate
            (if (>= success-rate TIER-PLATINUM)
                (ok "Platinum")
                (if (>= success-rate TIER-GOLD)
                    (ok "Gold")
                    (if (>= success-rate TIER-SILVER)
                        (ok "Silver")
                        (if (>= success-rate TIER-BRONZE)
                            (ok "Bronze")
                            (ok "Unranked")
                        )
                    )
                )
            )
        error-value (err error-value)
    )
)

;; Get total operators count
(define-read-only (get-total-operators)
    (var-get total-operators)
)

;; Get total launches count
(define-read-only (get-total-launches)
    (var-get total-launches)
)

;; Get reputation token balance
(define-read-only (get-reputation-balance (account principal))
    (ft-get-balance reputation-token account)
)

;; Get operator's launch ID by index
(define-read-only (get-operator-launch-at-index (operator principal) (index uint))
    (map-get? operator-launches { operator: operator, index: index })
)

;; Get operator's total launch count
(define-read-only (get-operator-launch-count (operator principal))
    (default-to u0 (map-get? operator-launch-count operator))
)

;; Check if operator is registered
(define-read-only (is-operator-registered (operator principal))
    (is-some (map-get? operators operator))
)

;; Get token name
(define-read-only (get-name)
    (ok "PadSuccess Reputation Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "PADREP")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u0)
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply reputation-token))
)

;; private functions

;; Award reputation tokens based on operator's current success rate
(define-private (award-reputation-tokens (operator principal))
    (match (get-success-rate operator)
        success-rate
            (let
                (
                    (reward-amount
                        (if (>= success-rate TIER-PLATINUM)
                            REWARD-PLATINUM
                            (if (>= success-rate TIER-GOLD)
                                REWARD-GOLD
                                (if (>= success-rate TIER-SILVER)
                                    REWARD-SILVER
                                    (if (>= success-rate TIER-BRONZE)
                                        REWARD-BRONZE
                                        u0
                                    )
                                )
                            )
                        )
                    )
                )
                (if (> reward-amount u0)
                    (begin
                        (try! (ft-mint? reputation-token reward-amount operator))
                        ;; Update reputation score in operator profile
                        (match (map-get? operators operator)
                            operator-data
                                (begin
                                    (map-set operators operator
                                        (merge operator-data
                                            { reputation-score: (+ (get reputation-score operator-data) reward-amount) }
                                        )
                                    )
                                    (ok true)
                                )
                            (ok true)
                        )
                    )
                    (ok true)
                )
            )
        error-value (err error-value)
    )
)
