;; Title: QuasarLoom Arcade - On-Chain Play & Prize Engine for Stacks
;; Summary:
;; A lean, extensible on-chain gaming kernel that mints game NFTs, registers
;; players, tracks performance, and allocates prize payouts under admin control.
;;
;; Description:
;; QuasarLoom Arcade provides a single smart-contract surface for running
;; competitive game loops on Stacks. It includes:
;;  - Non-fungible "game-asset" collectibles with rich metadata.
;;  - Player onboarding with fee capture and leaderboard state.
;;  - Admin-gated score updates with automatic game counters.
;;  - Deterministic reward computation and distribution scaffolding.
;;  - A minimal admin whitelist to delegate operational authority.
;; Guardrails around input validation, principal safety checks, and transfer
;; permissions help keep interactions predictable and secure.

;; Errors

(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-INVALID-GAME-ASSET (err u2))
(define-constant ERR-INSUFFICIENT-FUNDS (err u3))
(define-constant ERR-TRANSFER-FAILED (err u4))
(define-constant ERR-LEADERBOARD-FULL (err u5))
(define-constant ERR-ALREADY-REGISTERED (err u6))
(define-constant ERR-INVALID-REWARD (err u7))
(define-constant ERR-INVALID-INPUT (err u8))
(define-constant ERR-INVALID-SCORE (err u9))
(define-constant ERR-INVALID-FEE (err u10))
(define-constant ERR-INVALID-ENTRIES (err u11))
(define-constant ERR-PLAYER-NOT-FOUND (err u12))

;; Global State

(define-data-var game-fee uint u10)
(define-data-var max-leaderboard-entries uint u50)
(define-data-var total-prize-pool uint u0) ;; reserved for future prize funding flows
(define-data-var total-game-assets uint u0)

;; Tokens

(define-non-fungible-token game-asset uint)

;; Rich metadata for each game-asset
(define-map game-asset-metadata
  { token-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    rarity: (string-ascii 20),
    power-level: uint,
  }
)

;; Players & Leaderboard

(define-map leaderboard
  { player: principal }
  {
    score: uint,
    games-played: uint,
    total-rewards: uint,
  }
)

;; Administration

(define-map game-admin-whitelist
  principal
  bool
)

;; Initial setup - contract deployer becomes the first admin
(map-set game-admin-whitelist tx-sender true)

;; Read-Only Guards & Helpers

;; Is 'sender' a whitelisted admin?
(define-read-only (is-game-admin (sender principal))
  (default-to false (map-get? game-admin-whitelist sender))
)

;; Generic non-empty string check (<= 200 chars by type)
(define-read-only (is-valid-string (input (string-ascii 200)))
  (> (len input) u0)
)

;; Principal must not be the tx-sender nor the contract itself
(define-read-only (is-valid-principal (input principal))
  (and
    (not (is-eq input tx-sender))
    (not (is-eq input (as-contract tx-sender)))
  )
)

;; Stricter principal check: must be admin or an existing player
(define-read-only (is-safe-principal (input principal))
  (and
    (is-valid-principal input)
    (or
      (is-game-admin input)
      (is-some (map-get? leaderboard { player: input }))
    )
  )
)

;; Public: Administration

(define-public (add-game-admin (new-admin principal))
  (begin
    (asserts! (is-game-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-safe-principal new-admin) ERR-INVALID-INPUT)
    (map-set game-admin-whitelist new-admin true)
    (ok true)
  )
)

;; Public: Game Asset Lifecycle

(define-public (mint-game-asset
    (name (string-ascii 50))
    (description (string-ascii 200))
    (rarity (string-ascii 20))
    (power-level uint)
  )
  (let ((token-id (+ (var-get total-game-assets) u1)))
    (asserts! (is-game-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-string name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string description) ERR-INVALID-INPUT)
    (asserts! (is-valid-string rarity) ERR-INVALID-INPUT)
    (asserts! (and (>= power-level u0) (<= power-level u1000)) ERR-INVALID-INPUT)

    (try! (nft-mint? game-asset token-id tx-sender))

    (map-set game-asset-metadata { token-id: token-id } {
      name: name,
      description: description,
      rarity: rarity,
      power-level: power-level,
    })

    (var-set total-game-assets token-id)
    (ok token-id)
  )
)

(define-public (transfer-game-asset
    (token-id uint)
    (recipient principal)
  )
  (begin
    (asserts!
      (is-eq tx-sender
        (unwrap! (nft-get-owner? game-asset token-id) ERR-INVALID-GAME-ASSET)
      )
      ERR-NOT-AUTHORIZED
    )
    (asserts! (is-safe-principal recipient) ERR-INVALID-INPUT)
    (nft-transfer? game-asset token-id tx-sender recipient)
  )
)

;; Public: Player Lifecycle

(define-public (register-player)
  (let ((registration-fee (var-get game-fee)))
    (asserts! (>= (stx-get-balance tx-sender) registration-fee)
      ERR-INSUFFICIENT-FUNDS
    )
    (asserts! (is-none (map-get? leaderboard { player: tx-sender }))
      ERR-ALREADY-REGISTERED
    )

    (try! (stx-transfer? registration-fee tx-sender (as-contract tx-sender)))

    (map-set leaderboard { player: tx-sender } {
      score: u0,
      games-played: u0,
      total-rewards: u0,
    })

    (ok true)
  )
)

;; Public: Scores & Rewards

(define-public (update-player-score
    (player principal)
    (new-score uint)
  )
  (let ((current-stats (unwrap! (map-get? leaderboard { player: player }) ERR-PLAYER-NOT-FOUND)))
    (asserts! (is-game-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-safe-principal player) ERR-INVALID-INPUT)
    (asserts! (and (>= new-score u0) (<= new-score u10000)) ERR-INVALID-SCORE)

    (map-set leaderboard { player: player }
      (merge current-stats {
        score: new-score,
        games-played: (+ (get games-played current-stats) u1),
      })
    )

    (ok true)
  )
)

(define-public (distribute-bitcoin-rewards)
  (let ((top-players (get-top-players)))
    (asserts! (is-game-admin tx-sender) ERR-NOT-AUTHORIZED)

    (try! (fold distribute-reward (filter is-valid-reward-candidate top-players)
      (ok true)
    ))

    (ok true)
  )
)

;; Private: Reward Logic

(define-private (is-valid-reward-candidate (player principal))
  (match (map-get? leaderboard { player: player })
    stats (and
      (> (get score stats) u0)
      (is-safe-principal player)
    )
    false
  )
)

(define-private (distribute-reward
    (player principal)
    (previous-result (response bool uint))
  )
  (match (map-get? leaderboard { player: player })
    player-stats (let ((reward-amount (calculate-reward (get score player-stats))))
      (if (and (is-ok previous-result) (> reward-amount u0))
        (begin
          (map-set leaderboard { player: player }
            (merge player-stats { total-rewards: (+ (get total-rewards player-stats) reward-amount) })
          )
          (ok true)
        )
        previous-result
      )
    )
    previous-result
  )
)

(define-private (calculate-reward (score uint))
  (if (and (> score u100) (<= score u10000))
    (* score u10)
    u0
  )
)

;; Read-Only: Views

;; Placeholder: replace with a sorted slice in future iterations
(define-read-only (get-top-players)
  (let ((max-entries (var-get max-leaderboard-entries)))
    (list tx-sender)
  )
)

;; Public: Game Configuration

(define-public (initialize-game
    (entry-fee uint)
    (max-entries uint)
  )
  (begin
    (asserts! (is-game-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= entry-fee u1) (<= entry-fee u1000)) ERR-INVALID-FEE)
    (asserts! (and (>= max-entries u1) (<= max-entries u500)) ERR-INVALID-ENTRIES)

    (var-set game-fee entry-fee)
    (var-set max-leaderboard-entries max-entries)

    (ok true)
  )
)
