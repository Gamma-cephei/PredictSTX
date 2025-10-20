;; title: PredictSTX
;; version: 1.0.0
;; summary: Binary options prediction market for crypto prices and events
;; description: A decentralized prediction market where users can create and participate in binary outcome markets

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-market-not-found (err u101))
(define-constant err-market-closed (err u102))
(define-constant err-market-already-resolved (err u103))
(define-constant err-insufficient-amount (err u104))
(define-constant err-market-not-resolved (err u105))
(define-constant err-no-position (err u106))
(define-constant err-market-expired (err u107))
(define-constant err-market-not-expired (err u108))
(define-constant err-invalid-outcome (err u109))
(define-constant err-already-claimed (err u110))

(define-constant min-bet-amount u1000000) ;; 1 STX minimum bet

;; data vars
;;
(define-data-var market-nonce uint u0)
(define-data-var platform-fee-percent uint u2) ;; 2% platform fee

;; data maps
;;
;; Market structure
(define-map markets
    uint
    {
        creator: principal,
        title: (string-ascii 256),
        description: (string-ascii 512),
        expiry-block: uint,
        resolved: bool,
        winning-outcome: (optional bool),
        total-yes-amount: uint,
        total-no-amount: uint,
        is-active: bool
    }
)

;; User positions in markets
(define-map positions
    {market-id: uint, user: principal}
    {
        yes-amount: uint,
        no-amount: uint,
        claimed: bool
    }
)

;; public functions
;;

;; Create a new prediction market
(define-public (create-market (title (string-ascii 256)) (description (string-ascii 512)) (duration-blocks uint))
    (let
        (
            (market-id (var-get market-nonce))
            (expiry-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (> duration-blocks u0) err-market-expired)
        (map-set markets market-id
            {
                creator: tx-sender,
                title: title,
                description: description,
                expiry-block: expiry-block,
                resolved: false,
                winning-outcome: none,
                total-yes-amount: u0,
                total-no-amount: u0,
                is-active: true
            }
        )
        (var-set market-nonce (+ market-id u1))
        (ok market-id)
    )
)

;; Place a bet on YES or NO outcome
(define-public (place-bet (market-id uint) (outcome bool) (amount uint))
    (let
        (
            (market (unwrap! (map-get? markets market-id) err-market-not-found))
            (current-position (default-to {yes-amount: u0, no-amount: u0, claimed: false}
                (map-get? positions {market-id: market-id, user: tx-sender})))
        )
        ;; Validations
        (asserts! (get is-active market) err-market-closed)
        (asserts! (not (get resolved market)) err-market-already-resolved)
        (asserts! (< stacks-block-height (get expiry-block market)) err-market-expired)
        (asserts! (>= amount min-bet-amount) err-insufficient-amount)

        ;; Transfer STX from user to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update market totals and user position
        (if outcome
            ;; Betting on YES
            (begin
                (map-set markets market-id
                    (merge market {total-yes-amount: (+ (get total-yes-amount market) amount)}))
                (map-set positions {market-id: market-id, user: tx-sender}
                    (merge current-position {yes-amount: (+ (get yes-amount current-position) amount)}))
            )
            ;; Betting on NO
            (begin
                (map-set markets market-id
                    (merge market {total-no-amount: (+ (get total-no-amount market) amount)}))
                (map-set positions {market-id: market-id, user: tx-sender}
                    (merge current-position {no-amount: (+ (get no-amount current-position) amount)}))
            )
        )
        (ok true)
    )
)

;; Resolve a market (only creator can resolve before expiry, anyone can after)
(define-public (resolve-market (market-id uint) (winning-outcome bool))
    (let
        (
            (market (unwrap! (map-get? markets market-id) err-market-not-found))
        )
        ;; Validations
        (asserts! (get is-active market) err-market-closed)
        (asserts! (not (get resolved market)) err-market-already-resolved)

        ;; Only creator can resolve before expiry, anyone can after expiry
        (asserts!
            (or
                (is-eq tx-sender (get creator market))
                (>= stacks-block-height (get expiry-block market))
            )
            err-owner-only
        )

        ;; Mark market as resolved with winning outcome
        (map-set markets market-id
            (merge market {
                resolved: true,
                winning-outcome: (some winning-outcome),
                is-active: false
            })
        )
        (ok true)
    )
)

;; Claim winnings from a resolved market
(define-public (claim-winnings (market-id uint))
    (let
        (
            (market (unwrap! (map-get? markets market-id) err-market-not-found))
            (position (unwrap! (map-get? positions {market-id: market-id, user: tx-sender}) err-no-position))
            (winning-outcome (unwrap! (get winning-outcome market) err-market-not-resolved))
        )
        ;; Validations
        (asserts! (get resolved market) err-market-not-resolved)
        (asserts! (not (get claimed position)) err-already-claimed)

        (let
            (
                (total-pool (+ (get total-yes-amount market) (get total-no-amount market)))
                (winning-pool (if winning-outcome (get total-yes-amount market) (get total-no-amount market)))
                (user-winning-amount (if winning-outcome (get yes-amount position) (get no-amount position)))
                (payout (calculate-payout user-winning-amount winning-pool total-pool))
            )
            ;; User must have bet on the winning outcome
            (asserts! (> user-winning-amount u0) err-no-position)

            ;; Mark as claimed
            (map-set positions {market-id: market-id, user: tx-sender}
                (merge position {claimed: true}))

            ;; Transfer winnings to user
            (if (> payout u0)
                (try! (as-contract (stx-transfer? payout tx-sender tx-sender)))
                false
            )

            (ok payout)
        )
    )
)

;; Close a market (only creator, only if not resolved)
(define-public (close-market (market-id uint))
    (let
        (
            (market (unwrap! (map-get? markets market-id) err-market-not-found))
        )
        (asserts! (is-eq tx-sender (get creator market)) err-owner-only)
        (asserts! (not (get resolved market)) err-market-already-resolved)

        (map-set markets market-id
            (merge market {is-active: false}))
        (ok true)
    )
)

;; read only functions
;;

;; Get market details
(define-read-only (get-market (market-id uint))
    (map-get? markets market-id)
)

;; Get user position in a market
(define-read-only (get-position (market-id uint) (user principal))
    (map-get? positions {market-id: market-id, user: user})
)

;; Get current market nonce (total markets created)
(define-read-only (get-market-nonce)
    (ok (var-get market-nonce))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percent))
)

;; Calculate potential payout for a user
(define-read-only (calculate-potential-payout (market-id uint) (user principal))
    (let
        (
            (market (unwrap! (map-get? markets market-id) err-market-not-found))
            (position (unwrap! (map-get? positions {market-id: market-id, user: user}) err-no-position))
        )
        (ok {
            yes-payout: (calculate-payout
                (get yes-amount position)
                (get total-yes-amount market)
                (+ (get total-yes-amount market) (get total-no-amount market))),
            no-payout: (calculate-payout
                (get no-amount position)
                (get total-no-amount market)
                (+ (get total-yes-amount market) (get total-no-amount market)))
        })
    )
)

;; private functions
;;

;; Calculate payout for a winning position
(define-private (calculate-payout (user-amount uint) (winning-pool uint) (total-pool uint))
    (if (or (is-eq winning-pool u0) (is-eq user-amount u0))
        u0
        (let
            (
                (fee (/ (* total-pool (var-get platform-fee-percent)) u100))
                (net-pool (- total-pool fee))
                (user-share (/ (* net-pool user-amount) winning-pool))
            )
            user-share
        )
    )
)
