;; title: drone_racing_league_registry
;; version: 1.0.0
;; summary: Smart contract for Drone Racing League Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var league-owner principal tx-sender)
(define-data-var total-pilots uint u0)
(define-data-var total-races uint u0)

(define-map pilots
  { pilot-id: uint }
  {
    address: principal,
    name: (string-ascii 50),
    wins: uint,
    losses: uint,
    registered-at: uint
  }
)

(define-map races
  { race-id: uint }
  {
    name: (string-ascii 100),
    pilot-1: uint,
    pilot-2: uint,
    winner: (optional uint),
    completed: bool,
    created-at: uint
  }
)

(define-map pilot-addresses
  { address: principal }
  { pilot-id: uint }
)

(define-public (register-pilot (name (string-ascii 50)))
  (let
    (
      (new-id (+ (var-get total-pilots) u1))
      (existing (map-get? pilot-addresses { address: tx-sender }))
    )
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set pilots
          { pilot-id: new-id }
          {
            address: tx-sender,
            name: name,
            wins: u0,
            losses: u0,
            registered-at: burn-block-height
          }
        )
        (map-set pilot-addresses
          { address: tx-sender }
          { pilot-id: new-id }
        )
        (var-set total-pilots new-id)
        (ok new-id)
      )
    )
  )
)

(define-public (create-race (name (string-ascii 100)) (pilot-1-id uint) (pilot-2-id uint))
  (let
    (
      (new-race-id (+ (var-get total-races) u1))
      (p1 (map-get? pilots { pilot-id: pilot-1-id }))
      (p2 (map-get? pilots { pilot-id: pilot-2-id }))
    )
    (if (and (is-some p1) (is-some p2))
      (begin
        (map-set races
          { race-id: new-race-id }
          {
            name: name,
            pilot-1: pilot-1-id,
            pilot-2: pilot-2-id,
            winner: none,
            completed: false,
            created-at: burn-block-height
          }
        )
        (var-set total-races new-race-id)
        (ok new-race-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (complete-race (race-id uint) (winner-id uint))
  (let
    (
      (race (map-get? races { race-id: race-id }))
      (winner (map-get? pilots { pilot-id: winner-id }))
    )
    (if (and (is-some race) (is-some winner))
      (begin
        (map-set races
          { race-id: race-id }
          (merge (unwrap! race (err ERR-NOT-FOUND)) { winner: (some winner-id), completed: true })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-pilot (pilot-id uint))
  (map-get? pilots { pilot-id: pilot-id })
)

(define-read-only (get-race (race-id uint))
  (map-get? races { race-id: race-id })
)

(define-read-only (get-pilot-by-address (address principal))
  (map-get? pilot-addresses { address: address })
)

(define-read-only (get-league-stats)
  {
    total-pilots: (var-get total-pilots),
    total-races: (var-get total-races)
  }
)
