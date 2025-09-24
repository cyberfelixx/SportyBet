;; SportyBet - Synthetic Prediction Markets for Sports
;; Built on Stacks Blockchain using Clarity

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-market-closed (err u104))
(define-constant err-market-not-resolved (err u105))
(define-constant err-already-resolved (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-invalid-outcome (err u108))
(define-constant err-already-claimed (err u109))

;; Data Variables
(define-data-var market-counter uint u0)
(define-data-var oracle-fee-rate uint u250) ;; 2.5% in basis points

;; Data Maps

;; Market structure
(define-map markets
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50), ;; "football", "basketball", "tennis", etc.
        creator: principal,
        end-time: uint,
        resolution-time: uint,
        total-pool: uint,
        outcome-count: uint,
        is-resolved: bool,
        winning-outcome: (optional uint),
        oracle: principal
    }
)

;; Market outcomes (e.g., "Team A wins", "Over 2.5 goals", etc.)
(define-map market-outcomes
    {market-id: uint, outcome-id: uint}
    {
        description: (string-ascii 200),
        total-staked: uint,
        probability: uint ;; Implied probability in basis points (0-10000)
    }
)

;; User positions in markets
(define-map user-positions
    {user: principal, market-id: uint, outcome-id: uint}
    {
        amount-staked: uint,
        shares: uint,
        claimed: bool
    }
)

;; Oracle permissions
(define-map authorized-oracles principal bool)

;; Market statistics for performance metrics
(define-map market-stats
    uint
    {
        total-participants: uint,
        volume: uint,
        created-at: uint
    }
)

;; Private Functions

;; Calculate shares based on stake and current probability
(define-private (calculate-shares (stake uint) (probability uint))
    (if (> probability u0)
        (/ (* stake u10000) probability)
        u0
    )
)

;; Update market probability after new stake
(define-private (update-probability (market-id uint) (outcome-id uint) (new-stake uint))
    (let ((market (unwrap! (map-get? markets market-id) false))
          (outcome (unwrap! (map-get? market-outcomes {market-id: market-id, outcome-id: outcome-id}) false))
          (total-outcome-stake (+ (get total-staked outcome) new-stake))
          (total-market-pool (+ (get total-pool market) new-stake)))
        (let ((new-probability (if (> total-market-pool u0)
                                   (/ (* total-outcome-stake u10000) total-market-pool)
                                   u0)))
            (map-set market-outcomes
                {market-id: market-id, outcome-id: outcome-id}
                (merge outcome {
                    total-staked: total-outcome-stake,
                    probability: new-probability
                })
            )
            (map-set markets market-id
                (merge market {total-pool: total-market-pool})
            )
            true
        )
    )
)

;; Public Functions

;; Initialize contract (only owner)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles contract-owner true)
        (ok true)
    )
)

;; Add authorized oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Create new prediction market
(define-public (create-market 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (end-time uint)
    (resolution-time uint)
    (outcome-0 (string-ascii 200))
    (outcome-1 (string-ascii 200))
    (outcome-2 (optional (string-ascii 200)))
    (outcome-3 (optional (string-ascii 200)))
    (outcome-4 (optional (string-ascii 200)))
    (oracle principal))
    (let ((market-id (+ (var-get market-counter) u1))
          (outcome-count (+ u2 
                           (if (is-some outcome-2) u1 u0)
                           (if (is-some outcome-3) u1 u0)
                           (if (is-some outcome-4) u1 u0))))
        (asserts! (> end-time burn-block-height) (err u110))
        (asserts! (> resolution-time end-time) (err u111))
        
        ;; Create market
        (map-set markets market-id {
            title: title,
            description: description,
            category: category,
            creator: tx-sender,
            end-time: end-time,
            resolution-time: resolution-time,
            total-pool: u0,
            outcome-count: outcome-count,
            is-resolved: false,
            winning-outcome: none,
            oracle: oracle
        })
        
        ;; Create market stats
        (map-set market-stats market-id {
            total-participants: u0,
            volume: u0,
            created-at: burn-block-height
        })
        
        ;; Create outcomes manually (avoid recursion)
        (let ((equal-probability (/ u10000 outcome-count)))
            ;; Outcome 0 (required)
            (map-set market-outcomes
                {market-id: market-id, outcome-id: u0}
                {
                    description: outcome-0,
                    total-staked: u0,
                    probability: equal-probability
                }
            )
            ;; Outcome 1 (required)
            (map-set market-outcomes
                {market-id: market-id, outcome-id: u1}
                {
                    description: outcome-1,
                    total-staked: u0,
                    probability: equal-probability
                }
            )
            ;; Outcome 2 (optional)
            (if (is-some outcome-2)
                (map-set market-outcomes
                    {market-id: market-id, outcome-id: u2}
                    {
                        description: (unwrap-panic outcome-2),
                        total-staked: u0,
                        probability: equal-probability
                    }
                )
                true
            )
            ;; Outcome 3 (optional)
            (if (is-some outcome-3)
                (map-set market-outcomes
                    {market-id: market-id, outcome-id: u3}
                    {
                        description: (unwrap-panic outcome-3),
                        total-staked: u0,
                        probability: equal-probability
                    }
                )
                true
            )
            ;; Outcome 4 (optional)
            (if (is-some outcome-4)
                (map-set market-outcomes
                    {market-id: market-id, outcome-id: u4}
                    {
                        description: (unwrap-panic outcome-4),
                        total-staked: u0,
                        probability: equal-probability
                    }
                )
                true
            )
        )
        
        ;; Update counter and return
        (begin
            (var-set market-counter market-id)
            (ok market-id)
        )
    )
)

;; Place bet on market outcome
(define-public (place-bet (market-id uint) (outcome-id uint) (amount uint))
    (let ((market (unwrap! (map-get? markets market-id) err-not-found))
          (outcome (unwrap! (map-get? market-outcomes {market-id: market-id, outcome-id: outcome-id}) err-not-found))
          (existing-position (map-get? user-positions {user: tx-sender, market-id: market-id, outcome-id: outcome-id})))
        
        ;; Validate bet
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (< burn-block-height (get end-time market)) err-market-closed)
        (asserts! (< outcome-id (get outcome-count market)) err-invalid-outcome)
        (asserts! (not (get is-resolved market)) err-already-resolved)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Calculate shares
        (let ((shares (calculate-shares amount (get probability outcome)))
              (current-stake (if (is-some existing-position)
                                 (get amount-staked (unwrap-panic existing-position))
                                 u0))
              (current-shares (if (is-some existing-position)
                                  (get shares (unwrap-panic existing-position))
                                  u0)))
            
            ;; Update user position
            (map-set user-positions
                {user: tx-sender, market-id: market-id, outcome-id: outcome-id}
                {
                    amount-staked: (+ current-stake amount),
                    shares: (+ current-shares shares),
                    claimed: false
                }
            )
            
            ;; Update probabilities and market state
            (update-probability market-id outcome-id amount)
            
            ;; Update market stats
            (let ((stats (unwrap! (map-get? market-stats market-id) err-not-found)))
                (map-set market-stats market-id
                    (merge stats {
                        volume: (+ (get volume stats) amount),
                        total-participants: (if (is-none existing-position)
                                                (+ (get total-participants stats) u1)
                                                (get total-participants stats))
                    })
                )
            )
            
            (ok {shares: shares, probability: (get probability outcome)})
        )
    )
)

;; Resolve market (oracle only)
(define-public (resolve-market (market-id uint) (winning-outcome-id uint))
    (let ((market (unwrap! (map-get? markets market-id) err-not-found)))
        (asserts! (default-to false (map-get? authorized-oracles tx-sender)) err-owner-only)
        (asserts! (> burn-block-height (get resolution-time market)) (err u115))
        (asserts! (not (get is-resolved market)) err-already-resolved)
        (asserts! (< winning-outcome-id (get outcome-count market)) err-invalid-outcome)
        
        (map-set markets market-id
            (merge market {
                is-resolved: true,
                winning-outcome: (some winning-outcome-id)
            })
        )
        (ok true)
    )
)

;; Claim winnings
(define-public (claim-winnings (market-id uint) (outcome-id uint))
    (let ((market (unwrap! (map-get? markets market-id) err-not-found))
          (position (unwrap! (map-get? user-positions {user: tx-sender, market-id: market-id, outcome-id: outcome-id}) err-not-found))
          (winning-outcome (unwrap! (get winning-outcome market) err-market-not-resolved)))
        
        (asserts! (get is-resolved market) err-market-not-resolved)
        (asserts! (not (get claimed position)) err-already-claimed)
        
        (if (is-eq outcome-id winning-outcome)
            ;; User won - calculate payout
            (let ((total-pool (get total-pool market))
                  (oracle-fee (/ (* total-pool (var-get oracle-fee-rate)) u10000))
                  (payout-pool (- total-pool oracle-fee))
                  (winning-outcome-data (unwrap! (map-get? market-outcomes {market-id: market-id, outcome-id: winning-outcome}) err-not-found))
                  (total-winning-shares (/ (get total-staked winning-outcome-data) (get probability winning-outcome-data)))
                  (user-payout (if (> total-winning-shares u0)
                                   (/ (* (get shares position) payout-pool) total-winning-shares)
                                   u0)))
                
                ;; Mark as claimed
                (map-set user-positions
                    {user: tx-sender, market-id: market-id, outcome-id: outcome-id}
                    (merge position {claimed: true})
                )
                
                ;; Transfer payout
                (if (> user-payout u0)
                    (try! (as-contract (stx-transfer? user-payout tx-sender tx-sender)))
                    true
                )
                (ok user-payout)
            )
            ;; User lost
            (begin
                (map-set user-positions
                    {user: tx-sender, market-id: market-id, outcome-id: outcome-id}
                    (merge position {claimed: true})
                )
                (ok u0)
            )
        )
    )
)

;; Claim oracle fee (oracle only)
(define-public (claim-oracle-fee (market-id uint))
    (let ((market (unwrap! (map-get? markets market-id) err-not-found)))
        (asserts! (is-eq tx-sender (get oracle market)) err-owner-only)
        (asserts! (get is-resolved market) err-market-not-resolved)
        
        (let ((oracle-fee (/ (* (get total-pool market) (var-get oracle-fee-rate)) u10000)))
            (if (> oracle-fee u0)
                (try! (as-contract (stx-transfer? oracle-fee tx-sender tx-sender)))
                true
            )
            (ok oracle-fee)
        )
    )
)

;; Read-only functions

(define-read-only (get-market (market-id uint))
    (map-get? markets market-id)
)

(define-read-only (get-market-outcome (market-id uint) (outcome-id uint))
    (map-get? market-outcomes {market-id: market-id, outcome-id: outcome-id})
)

(define-read-only (get-user-position (user principal) (market-id uint) (outcome-id uint))
    (map-get? user-positions {user: user, market-id: market-id, outcome-id: outcome-id})
)

(define-read-only (get-market-stats (market-id uint))
    (map-get? market-stats market-id)
)

(define-read-only (get-market-counter)
    (var-get market-counter)
)

(define-read-only (is-authorized-oracle (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)