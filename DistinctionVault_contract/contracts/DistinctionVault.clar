;; title: DistinctionVault
;; version: 1.0.0
;; summary: Excellence recognition contract for industry distinction and professional milestone acknowledgment
;; description: Features nomination aggregation and community laureate selection with transparent voting mechanisms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-open (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-invalid-distinction (err u108))

;; Data Variables
(define-data-var next-distinction-id uint u1)
(define-data-var next-nomination-id uint u1)

;; Data Maps

;; Distinction categories (e.g., "Innovation Leader", "Industry Pioneer", "Excellence Award")
(define-map distinctions
    uint
    {
        name: (string-ascii 100),
        description: (string-utf8 500),
        creator: principal,
        created-at: uint,
        active: bool,
        voting-open: bool,
        voting-ends-at: uint
    }
)

;; Nominations for distinctions
(define-map nominations
    uint
    {
        distinction-id: uint,
        nominee: principal,
        nominator: principal,
        reason: (string-utf8 500),
        achievements: (string-utf8 1000),
        created-at: uint,
        vote-count: uint,
        selected-as-laureate: bool
    }
)

;; Track votes for nominations
(define-map votes
    {nomination-id: uint, voter: principal}
    {voted-at: uint}
)

;; Track laureates - winners of distinctions
(define-map laureates
    {distinction-id: uint, laureate: principal}
    {
        nomination-id: uint,
        selected-at: uint,
        total-votes: uint
    }
)

;; Track user statistics
(define-map user-stats
    principal
    {
        nominations-received: uint,
        nominations-made: uint,
        votes-cast: uint,
        laureate-count: uint
    }
)

;; Public Functions

;; Create a new distinction category
(define-public (create-distinction (name (string-ascii 100)) (description (string-utf8 500)) (voting-duration uint))
    (let
        (
            (distinction-id (var-get next-distinction-id))
        )
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (> voting-duration u0) err-invalid-input)

        (map-set distinctions distinction-id
            {
                name: name,
                description: description,
                creator: tx-sender,
                created-at: stacks-block-height,
                active: true,
                voting-open: false,
                voting-ends-at: u0
            }
        )

        (var-set next-distinction-id (+ distinction-id u1))
        (ok distinction-id)
    )
)

;; Nominate someone for a distinction
(define-public (nominate (distinction-id uint) (nominee principal) (reason (string-utf8 500)) (achievements (string-utf8 1000)))
    (let
        (
            (distinction (unwrap! (map-get? distinctions distinction-id) err-not-found))
            (nomination-id (var-get next-nomination-id))
            (nominee-stats (default-to {nominations-received: u0, nominations-made: u0, votes-cast: u0, laureate-count: u0}
                                      (map-get? user-stats nominee)))
            (nominator-stats (default-to {nominations-received: u0, nominations-made: u0, votes-cast: u0, laureate-count: u0}
                                        (map-get? user-stats tx-sender)))
        )
        (asserts! (get active distinction) err-invalid-distinction)
        (asserts! (> (len reason) u0) err-invalid-input)
        (asserts! (not (is-eq nominee tx-sender)) err-invalid-input)

        ;; Create nomination
        (map-set nominations nomination-id
            {
                distinction-id: distinction-id,
                nominee: nominee,
                nominator: tx-sender,
                reason: reason,
                achievements: achievements,
                created-at: stacks-block-height,
                vote-count: u0,
                selected-as-laureate: false
            }
        )

        ;; Update stats
        (map-set user-stats nominee
            (merge nominee-stats {nominations-received: (+ (get nominations-received nominee-stats) u1)})
        )
        (map-set user-stats tx-sender
            (merge nominator-stats {nominations-made: (+ (get nominations-made nominator-stats) u1)})
        )

        (var-set next-nomination-id (+ nomination-id u1))
        (ok nomination-id)
    )
)

;; Open voting for a distinction
(define-public (open-voting (distinction-id uint) (duration uint))
    (let
        (
            (distinction (unwrap! (map-get? distinctions distinction-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator distinction)) err-unauthorized)
        (asserts! (get active distinction) err-invalid-distinction)
        (asserts! (not (get voting-open distinction)) err-voting-open)
        (asserts! (> duration u0) err-invalid-input)

        (map-set distinctions distinction-id
            (merge distinction {
                voting-open: true,
                voting-ends-at: (+ stacks-block-height duration)
            })
        )
        (ok true)
    )
)

;; Vote for a nomination
(define-public (vote (nomination-id uint))
    (let
        (
            (nomination (unwrap! (map-get? nominations nomination-id) err-not-found))
            (distinction-id (get distinction-id nomination))
            (distinction (unwrap! (map-get? distinctions distinction-id) err-not-found))
            (voter-stats (default-to {nominations-received: u0, nominations-made: u0, votes-cast: u0, laureate-count: u0}
                                    (map-get? user-stats tx-sender)))
        )
        (asserts! (get voting-open distinction) err-voting-closed)
        (asserts! (<= stacks-block-height (get voting-ends-at distinction)) err-voting-closed)
        (asserts! (is-none (map-get? votes {nomination-id: nomination-id, voter: tx-sender})) err-already-voted)

        ;; Record vote
        (map-set votes {nomination-id: nomination-id, voter: tx-sender}
            {voted-at: stacks-block-height}
        )

        ;; Update nomination vote count
        (map-set nominations nomination-id
            (merge nomination {vote-count: (+ (get vote-count nomination) u1)})
        )

        ;; Update voter stats
        (map-set user-stats tx-sender
            (merge voter-stats {votes-cast: (+ (get votes-cast voter-stats) u1)})
        )

        (ok true)
    )
)

;; Close voting and select laureate (winner with most votes)
(define-public (close-voting (distinction-id uint) (winning-nomination-id uint))
    (let
        (
            (distinction (unwrap! (map-get? distinctions distinction-id) err-not-found))
            (nomination (unwrap! (map-get? nominations winning-nomination-id) err-not-found))
            (laureate (get nominee nomination))
            (laureate-stats (default-to {nominations-received: u0, nominations-made: u0, votes-cast: u0, laureate-count: u0}
                                       (map-get? user-stats laureate)))
        )
        (asserts! (is-eq tx-sender (get creator distinction)) err-unauthorized)
        (asserts! (get voting-open distinction) err-voting-closed)
        (asserts! (> stacks-block-height (get voting-ends-at distinction)) err-voting-open)
        (asserts! (is-eq (get distinction-id nomination) distinction-id) err-invalid-input)

        ;; Close voting
        (map-set distinctions distinction-id
            (merge distinction {voting-open: false})
        )

        ;; Mark nomination as laureate
        (map-set nominations winning-nomination-id
            (merge nomination {selected-as-laureate: true})
        )

        ;; Record laureate
        (map-set laureates {distinction-id: distinction-id, laureate: laureate}
            {
                nomination-id: winning-nomination-id,
                selected-at: stacks-block-height,
                total-votes: (get vote-count nomination)
            }
        )

        ;; Update laureate stats
        (map-set user-stats laureate
            (merge laureate-stats {laureate-count: (+ (get laureate-count laureate-stats) u1)})
        )

        (ok true)
    )
)

;; Deactivate a distinction
(define-public (deactivate-distinction (distinction-id uint))
    (let
        (
            (distinction (unwrap! (map-get? distinctions distinction-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator distinction)) err-unauthorized)

        (map-set distinctions distinction-id
            (merge distinction {active: false})
        )
        (ok true)
    )
)

;; Read-only Functions

;; Get distinction details
(define-read-only (get-distinction (distinction-id uint))
    (ok (map-get? distinctions distinction-id))
)

;; Get nomination details
(define-read-only (get-nomination (nomination-id uint))
    (ok (map-get? nominations nomination-id))
)

;; Check if user has voted for a nomination
(define-read-only (has-voted (nomination-id uint) (voter principal))
    (ok (is-some (map-get? votes {nomination-id: nomination-id, voter: voter})))
)

;; Get laureate for a distinction
(define-read-only (get-laureate (distinction-id uint) (laureate principal))
    (ok (map-get? laureates {distinction-id: distinction-id, laureate: laureate}))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
    (ok (default-to {nominations-received: u0, nominations-made: u0, votes-cast: u0, laureate-count: u0}
                    (map-get? user-stats user)))
)

;; Get contract info
(define-read-only (get-contract-info)
    (ok {
        next-distinction-id: (var-get next-distinction-id),
        next-nomination-id: (var-get next-nomination-id),
        contract-owner: contract-owner
    })
)
