;; PestNet - Blockchain Pest Control Coordination System
;; A decentralized platform for coordinating pest control activities and rewarding participants

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-MISSION-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-BID-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-REGISTERED (err u105))
(define-constant ERR-NOT-REGISTERED (err u106))
(define-constant ERR-MISSION-EXPIRED (err u107))
(define-constant ERR-BID-TOO_LOW (err u108))
(define-constant ERR-ALREADY-VERIFIED (err u109))
(define-constant ERR-INVALID-PEST-TYPE (err u110))

;; Mission Status Constants
(define-constant STATUS-OPEN u0)
(define-constant STATUS-ASSIGNED u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-VERIFIED u4)
(define-constant STATUS-CANCELLED u5)

;; Pest Type Constants
(define-constant PEST-RODENTS u0)
(define-constant PEST-INSECTS u1)
(define-constant PEST-BIRDS u2)
(define-constant PEST-OTHER u3)

;; Data Variables
(define-data-var mission-counter uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps

;; Service Provider Information
(define-map service-providers
  principal
  {
    name: (string-ascii 50),
    contact: (string-ascii 100),
    specialties: (list 10 uint),
    reputation-score: uint,
    total-missions: uint,
    successful-missions: uint,
    registration-block: uint,
    is-active: bool
  }
)

;; Mission Information
(define-map missions
  uint
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    location: (string-ascii 200),
    pest-type: uint,
    severity: uint,
    reward-amount: uint,
    deadline: uint,
    status: uint,
    assigned-provider: (optional principal),
    creation-block: uint,
    completion-block: (optional uint),
    verification-count: uint,
    evidence-hash: (optional (buff 32))
  }
)

;; Bids for missions
(define-map mission-bids
  { mission-id: uint, provider: principal }
  {
    bid-amount: uint,
    proposed-timeline: uint,
    description: (string-ascii 300),
    bid-block: uint
  }
)

;; User reputation and rewards
(define-map user-stats
  principal
  {
    total-earned: uint,
    missions-created: uint,
    missions-completed: uint,
    reputation-points: uint,
    last-activity: uint
  }
)

;; Mission verifications
(define-map mission-verifications
  { mission-id: uint, verifier: principal }
  {
    is-verified: bool,
    verification-block: uint,
    comments: (string-ascii 200)
  }
)

;; Pest reports for community awareness
(define-map pest-reports
  uint
  {
    reporter: principal,
    location: (string-ascii 200),
    pest-type: uint,
    severity: uint,
    description: (string-ascii 300),
    photo-hash: (optional (buff 32)),
    report-block: uint,
    verified: bool
  }
)

(define-data-var report-counter uint u0)

;; Private Functions

;; Calculate reputation bonus based on provider's track record
(define-private (calculate-reputation-bonus (provider principal) (base-reward uint))
  (let (
    (provider-info (unwrap! (map-get? service-providers provider) u0))
    (reputation (get reputation-score provider-info))
    (bonus-multiplier (if (>= reputation u100) u20
                      (if (>= reputation u50) u10
                      (if (>= reputation u25) u5 u0))))
  )
    (/ (* base-reward bonus-multiplier) u100)
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (earned uint) (mission-type (string-ascii 10)))
  (let (
    (current-stats (default-to 
      { total-earned: u0, missions-created: u0, missions-completed: u0, 
        reputation-points: u0, last-activity: u0 }
      (map-get? user-stats user)
    ))
  )
    (map-set user-stats user
      (merge current-stats {
        total-earned: (+ (get total-earned current-stats) earned),
        missions-created: (if (is-eq mission-type "created")
          (+ (get missions-created current-stats) u1)
          (get missions-created current-stats)
        ),
        missions-completed: (if (is-eq mission-type "completed")
          (+ (get missions-completed current-stats) u1)
          (get missions-completed current-stats)
        ),
        reputation-points: (+ (get reputation-points current-stats) u1),
        last-activity: stacks-block-height
      })
    )
  )
)

;; Validate pest type
(define-private (is-valid-pest-type (pest-type uint))
  (or (is-eq pest-type PEST-RODENTS)
      (is-eq pest-type PEST-INSECTS)
      (is-eq pest-type PEST-BIRDS)
      (is-eq pest-type PEST-OTHER))
)

;; Public Functions

;; Register as a service provider
(define-public (register-service-provider 
  (name (string-ascii 50)) 
  (contact (string-ascii 100))
  (specialties (list 10 uint))
)
  (begin
    (asserts! (is-none (map-get? service-providers tx-sender)) ERR-ALREADY-REGISTERED)
    (asserts! (> (len name) u0) ERR-NOT-AUTHORIZED)
    
    (map-set service-providers tx-sender {
      name: name,
      contact: contact,
      specialties: specialties,
      reputation-score: u0,
      total-missions: u0,
      successful-missions: u0,
      registration-block: stacks-block-height,
      is-active: true
    })
    
    (update-user-stats tx-sender u0 "registered")
    (ok true)
  )
)

;; Create a pest control mission
(define-public (create-mission
  (title (string-ascii 100))
  (description (string-ascii 500))
  (location (string-ascii 200))
  (pest-type uint)
  (severity uint)
  (reward-amount uint)
  (deadline uint)
)
  (let (
    (mission-id (+ (var-get mission-counter) u1))
  )
    (asserts! (is-valid-pest-type pest-type) ERR-INVALID-PEST-TYPE)
    (asserts! (and (>= severity u1) (<= severity u10)) ERR-NOT-AUTHORIZED)
    (asserts! (>= reward-amount u1000) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> deadline stacks-block-height) ERR-MISSION-EXPIRED)
    (asserts! (> (len title) u0) ERR-NOT-AUTHORIZED)
    
    ;; Transfer reward to contract escrow
    (try! (stx-transfer? reward-amount tx-sender (as-contract tx-sender)))
    
    (map-set missions mission-id {
      creator: tx-sender,
      title: title,
      description: description,
      location: location,
      pest-type: pest-type,
      severity: severity,
      reward-amount: reward-amount,
      deadline: deadline,
      status: STATUS-OPEN,
      assigned-provider: none,
      creation-block: stacks-block-height,
      completion-block: none,
      verification-count: u0,
      evidence-hash: none
    })
    
    (var-set mission-counter mission-id)
    (var-set contract-balance (+ (var-get contract-balance) reward-amount))
    (update-user-stats tx-sender u0 "created")
    
    (ok mission-id)
  )
)

;; Place a bid on a mission
(define-public (place-bid
  (mission-id uint)
  (bid-amount uint)
  (proposed-timeline uint)
  (description (string-ascii 300))
)
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-MISSION-NOT-FOUND))
    (provider-info (unwrap! (map-get? service-providers tx-sender) ERR-NOT-REGISTERED))
  )
    (asserts! (is-eq (get status mission) STATUS-OPEN) ERR-INVALID-STATUS)
    (asserts! (> (get deadline mission) stacks-block-height) ERR-MISSION-EXPIRED)
    (asserts! (<= bid-amount (get reward-amount mission)) ERR-BID-TOO_LOW)
    (asserts! (get is-active provider-info) ERR-NOT-AUTHORIZED)
    
    (map-set mission-bids { mission-id: mission-id, provider: tx-sender } {
      bid-amount: bid-amount,
      proposed-timeline: proposed-timeline,
      description: description,
      bid-block: stacks-block-height
    })
    
    (ok true)
  )
)

;; Accept a bid and assign mission
(define-public (accept-bid (mission-id uint) (provider principal))
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-MISSION-NOT-FOUND))
    (bid (unwrap! (map-get? mission-bids { mission-id: mission-id, provider: provider }) ERR-BID-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get creator mission)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status mission) STATUS-OPEN) ERR-INVALID-STATUS)
    
    ;; Update mission status and assign provider
    (map-set missions mission-id
      (merge mission {
        status: STATUS-ASSIGNED,
        assigned-provider: (some provider)
      })
    )
    
    ;; Update provider statistics
    (let (
      (provider-info (unwrap! (map-get? service-providers provider) ERR-NOT-REGISTERED))
    )
      (map-set service-providers provider
        (merge provider-info {
          total-missions: (+ (get total-missions provider-info) u1)
        })
      )
    )
    
    (ok true)
  )
)

;; Start working on assigned mission
(define-public (start-mission (mission-id uint))
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-MISSION-NOT-FOUND))
  )
    (asserts! (is-eq (some tx-sender) (get assigned-provider mission)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status mission) STATUS-ASSIGNED) ERR-INVALID-STATUS)
    
    (map-set missions mission-id
      (merge mission { status: STATUS-IN-PROGRESS })
    )
    
    (ok true)
  )
)

;; Complete mission and submit evidence
(define-public (complete-mission (mission-id uint) (evidence-hash (buff 32)))
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-MISSION-NOT-FOUND))
  )
    (asserts! (is-eq (some tx-sender) (get assigned-provider mission)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status mission) STATUS-IN-PROGRESS) ERR-INVALID-STATUS)
    
    (map-set missions mission-id
      (merge mission {
        status: STATUS-COMPLETED,
        completion-block: (some stacks-block-height),
        evidence-hash: (some evidence-hash)
      })
    )
    
    (ok true)
  )
)

;; Verify completed mission
(define-public (verify-mission (mission-id uint) (comments (string-ascii 200)))
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-MISSION-NOT-FOUND))
  )
    (asserts! (not (is-eq tx-sender (get creator mission))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status mission) STATUS-COMPLETED) ERR-INVALID-STATUS)
    (asserts! (is-none (map-get? mission-verifications { mission-id: mission-id, verifier: tx-sender })) 
              ERR-ALREADY-VERIFIED)
    
    ;; Record verification
    (map-set mission-verifications { mission-id: mission-id, verifier: tx-sender } {
      is-verified: true,
      verification-block: stacks-block-height,
      comments: comments
    })
    
    ;; Update mission verification count
    (map-set missions mission-id
      (merge mission {
        verification-count: (+ (get verification-count mission) u1)
      })
    )
    
    ;; Auto-verify if enough verifications (3 or more)
    (if (>= (+ (get verification-count mission) u1) u3)
      (begin
        (map-set missions mission-id
          (merge mission { status: STATUS-VERIFIED })
        )
        (try! (distribute-rewards mission-id))
        (ok true)
      )
      (ok true)
    )
  )
)

;; Distribute rewards after verification
(define-public (distribute-rewards (mission-id uint))
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-MISSION-NOT-FOUND))
    (provider (unwrap! (get assigned-provider mission) ERR-NOT-AUTHORIZED))
    (base-reward (get reward-amount mission))
    (reputation-bonus (calculate-reputation-bonus provider base-reward))
    (total-reward (+ base-reward reputation-bonus))
  )
    (asserts! (is-eq (get status mission) STATUS-VERIFIED) ERR-INVALID-STATUS)
    (asserts! (or (is-eq tx-sender (get creator mission)) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    
    ;; Transfer reward to provider
    (try! (as-contract (stx-transfer? total-reward tx-sender provider)))
    
    ;; Update provider reputation and statistics
    (let (
      (provider-info (unwrap! (map-get? service-providers provider) ERR-NOT-REGISTERED))
    )
      (map-set service-providers provider
        (merge provider-info {
          reputation-score: (+ (get reputation-score provider-info) u10),
          successful-missions: (+ (get successful-missions provider-info) u1)
        })
      )
    )
    
    ;; Update contract balance and statistics
    (var-set contract-balance (- (var-get contract-balance) base-reward))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) total-reward))
    
    ;; Update user statistics
    (update-user-stats provider total-reward "completed")
    
    (ok total-reward)
  )
)

;; Report a pest sighting
(define-public (report-pest
  (location (string-ascii 200))
  (pest-type uint)
  (severity uint)
  (description (string-ascii 300))
  (photo-hash (optional (buff 32)))
)
  (let (
    (report-id (+ (var-get report-counter) u1))
  )
    (asserts! (is-valid-pest-type pest-type) ERR-INVALID-PEST-TYPE)
    (asserts! (and (>= severity u1) (<= severity u10)) ERR-NOT-AUTHORIZED)
    
    (map-set pest-reports report-id {
      reporter: tx-sender,
      location: location,
      pest-type: pest-type,
      severity: severity,
      description: description,
      photo-hash: photo-hash,
      report-block: stacks-block-height,
      verified: false
    })
    
    (var-set report-counter report-id)
    (update-user-stats tx-sender u10 "reported")
    
    (ok report-id)
  )
)

;; Emergency cancel mission (only by creator or contract owner)
(define-public (cancel-mission (mission-id uint))
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-MISSION-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get creator mission)) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status mission) STATUS-VERIFIED)) ERR-INVALID-STATUS)
    
    ;; Refund if not yet assigned or in early stages
    (if (or (is-eq (get status mission) STATUS-OPEN) (is-eq (get status mission) STATUS-ASSIGNED))
      (try! (as-contract (stx-transfer? (get reward-amount mission) tx-sender (get creator mission))))
      false
    )
    
    (map-set missions mission-id
      (merge mission { status: STATUS-CANCELLED })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get mission information
(define-read-only (get-mission-info (mission-id uint))
  (map-get? missions mission-id)
)

;; Get service provider information
(define-read-only (get-provider-info (provider principal))
  (map-get? service-providers provider)
)

;; Get user reputation and statistics
(define-read-only (get-user-reputation (user principal))
  (map-get? user-stats user)
)

;; Get mission count
(define-read-only (get-mission-count)
  (var-get mission-counter)
)

;; Get active missions (simplified - returns counter for now)
(define-read-only (get-active-missions)
  (var-get mission-counter)
)

;; Get bid information
(define-read-only (get-bid-info (mission-id uint) (provider principal))
  (map-get? mission-bids { mission-id: mission-id, provider: provider })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-missions: (var-get mission-counter),
    total-rewards-distributed: (var-get total-rewards-distributed),
    contract-balance: (var-get contract-balance),
    total-reports: (var-get report-counter)
  }
)

;; Get pest report information
(define-read-only (get-pest-report (report-id uint))
  (map-get? pest-reports report-id)
)

;; Get mission verification info
(define-read-only (get-verification-info (mission-id uint) (verifier principal))
  (map-get? mission-verifications { mission-id: mission-id, verifier: verifier })
)
