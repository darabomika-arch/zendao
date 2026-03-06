;; title: wellness-retreat-dao
;; version: 1.0.0
;; summary: Decentralized Wellness Retreat DAO for funding community health initiatives
;; description: A DAO that enables members to propose, vote on, and fund wellness retreat initiatives.
;;              Members contribute STX to join, create proposals, vote with token-weighted power,
;;              and manage treasury funds for approved wellness retreat projects.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u104))
(define-constant ERR-VOTING-CLOSED (err u105))
(define-constant ERR-VOTING-ACTIVE (err u106))
(define-constant ERR-ALREADY-VOTED (err u107))
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u109))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u110))
(define-constant ERR-INVALID-PROPOSAL (err u111))
(define-constant ERR-QUORUM-NOT-MET (err u112))
(define-constant ERR-RETREAT-COMPLETED (err u113))
(define-constant ERR-INVALID-DURATION (err u114))

;; Configuration Constants
(define-constant MINIMUM-CONTRIBUTION u1000000) ;; 1 STX minimum to join
(define-constant PROPOSAL-BOND u500000) ;; 0.5 STX to create proposal
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total voting power required
(define-constant APPROVAL-THRESHOLD u50) ;; 50% approval needed

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var total-members uint u0)
(define-data-var total-voting-power uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-retreats-funded uint u0)
(define-data-var dao-active bool true)

;; Data Maps

;; Member registry with contribution and voting power tracking
(define-map members
  principal
  {
    contribution: uint,
    voting-power: uint,
    joined-at: uint,
    proposals-created: uint,
    votes-cast: uint,
    active: bool
  }
)

;; Proposal tracking with detailed information
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount-requested: uint,
    retreat-duration: uint,
    retreat-location: (string-ascii 50),
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    total-votes: uint,
    executed: bool,
    approved: bool,
    completed: bool,
    organizer: principal
  }
)

;; Track individual votes per proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint, timestamp: uint }
)

;; Track proposal execution details
(define-map proposal-executions
  uint
  { executed-at: uint, executed-by: principal, amount-disbursed: uint }
)

;; Track retreat completion
(define-map retreat-completions
  uint
  { completed-at: uint, completion-notes: (string-ascii 200), verified: bool }
)

;; Member activity log
(define-map member-activity
  { member: principal, activity-id: uint }
  { action: (string-ascii 50), timestamp: uint, details: (string-ascii 100) }
)

;; Public Functions

;; Join the DAO by contributing STX
(define-public (join-dao (contribution uint))
  (let
    (
      (caller tx-sender)
      (existing-member (map-get? members caller))
    )
    (asserts! (>= contribution MINIMUM-CONTRIBUTION) ERR-INVALID-AMOUNT)
    (asserts! (is-none existing-member) ERR-ALREADY-MEMBER)
    (asserts! (var-get dao-active) ERR-NOT-AUTHORIZED)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? contribution caller (as-contract tx-sender)))
    
    ;; Register member
    (map-set members caller {
      contribution: contribution,
      voting-power: contribution,
      joined-at: stacks-block-height,
      proposals-created: u0,
      votes-cast: u0,
      active: true
    })
    
    ;; Update DAO state
    (var-set total-members (+ (var-get total-members) u1))
    (var-set total-voting-power (+ (var-get total-voting-power) contribution))
    (var-set treasury-balance (+ (var-get treasury-balance) contribution))
    
    (ok true)
  )
)

;; Add additional contribution to increase voting power
(define-public (add-contribution (amount uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (get active member-data) ERR-NOT-AUTHORIZED)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    ;; Update member data
    (map-set members caller (merge member-data {
      contribution: (+ (get contribution member-data) amount),
      voting-power: (+ (get voting-power member-data) amount)
    }))
    
    ;; Update DAO state
    (var-set total-voting-power (+ (var-get total-voting-power) amount))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    
    (ok true)
  )
)

;; Create a wellness retreat proposal
(define-public (create-proposal 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount-requested uint)
    (retreat-duration uint)
    (retreat-location (string-ascii 50))
    (organizer principal)
  )
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
      (proposal-id (+ (var-get proposal-counter) u1))
      (end-block (+ stacks-block-height VOTING-PERIOD))
    )
    (asserts! (get active member-data) ERR-NOT-AUTHORIZED)
    (asserts! (> amount-requested u0) ERR-INVALID-AMOUNT)
    (asserts! (> retreat-duration u0) ERR-INVALID-DURATION)
    (asserts! (<= amount-requested (var-get treasury-balance)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Charge proposal bond
    (try! (stx-transfer? PROPOSAL-BOND caller (as-contract tx-sender)))
    
    ;; Create proposal
    (map-set proposals proposal-id {
      proposer: caller,
      title: title,
      description: description,
      amount-requested: amount-requested,
      retreat-duration: retreat-duration,
      retreat-location: retreat-location,
      start-block: stacks-block-height,
      end-block: end-block,
      yes-votes: u0,
      no-votes: u0,
      total-votes: u0,
      executed: false,
      approved: false,
      completed: false,
      organizer: organizer
    })
    
    ;; Update member stats
    (map-set members caller (merge member-data {
      proposals-created: (+ (get proposals-created member-data) u1)
    }))
    
    ;; Update counter
    (var-set proposal-counter proposal-id)
    (var-set treasury-balance (+ (var-get treasury-balance) PROPOSAL-BOND))
    
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: caller }))
      (voting-power (get voting-power member-data))
    )
    (asserts! (get active member-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (asserts! (<= stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    
    ;; Record vote
    (map-set votes 
      { proposal-id: proposal-id, voter: caller }
      { vote: vote-for, voting-power: voting-power, timestamp: stacks-block-height }
    )
    
    ;; Update proposal vote counts
    (map-set proposals proposal-id (merge proposal {
      yes-votes: (if vote-for (+ (get yes-votes proposal) voting-power) (get yes-votes proposal)),
      no-votes: (if vote-for (get no-votes proposal) (+ (get no-votes proposal) voting-power)),
      total-votes: (+ (get total-votes proposal) voting-power)
    }))
    
    ;; Update member stats
    (map-set members caller (merge member-data {
      votes-cast: (+ (get votes-cast member-data) u1)
    }))
    
    (ok true)
  )
)

;; Execute approved proposal and disburse funds
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (total-power (var-get total-voting-power))
      (quorum-required (/ (* total-power QUORUM-PERCENTAGE) u100))
      (approval-required (/ (* (get total-votes proposal) APPROVAL-THRESHOLD) u100))
    )
    (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-ACTIVE)
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    (asserts! (>= (get total-votes proposal) quorum-required) ERR-QUORUM-NOT-MET)
    (asserts! (>= (get yes-votes proposal) approval-required) ERR-PROPOSAL-NOT-APPROVED)
    
    ;; Transfer funds to organizer
    (try! (as-contract (stx-transfer? (get amount-requested proposal) tx-sender (get organizer proposal))))
    
    ;; Mark proposal as executed and approved
    (map-set proposals proposal-id (merge proposal {
      executed: true,
      approved: true
    }))
    
    ;; Record execution
    (map-set proposal-executions proposal-id {
      executed-at: stacks-block-height,
      executed-by: caller,
      amount-disbursed: (get amount-requested proposal)
    })
    
    ;; Update treasury and stats
    (var-set treasury-balance (- (var-get treasury-balance) (get amount-requested proposal)))
    (var-set total-retreats-funded (+ (var-get total-retreats-funded) u1))
    
    (ok true)
  )
)

;; Mark retreat as completed
(define-public (complete-retreat (proposal-id uint) (completion-notes (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    (asserts! (or (is-eq caller (get organizer proposal)) (is-eq caller (get proposer proposal))) ERR-NOT-AUTHORIZED)
    (asserts! (get executed proposal) ERR-PROPOSAL-NOT-APPROVED)
    (asserts! (not (get completed proposal)) ERR-RETREAT-COMPLETED)
    
    ;; Mark as completed
    (map-set proposals proposal-id (merge proposal { completed: true }))
    
    ;; Record completion
    (map-set retreat-completions proposal-id {
      completed-at: stacks-block-height,
      completion-notes: completion-notes,
      verified: false
    })
    
    (ok true)
  )
)

;; Verify retreat completion (admin only)
(define-public (verify-retreat-completion (proposal-id uint))
  (let
    (
      (completion (unwrap! (map-get? retreat-completions proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set retreat-completions proposal-id (merge completion { verified: true }))
    (ok true)
  )
)

;; Emergency pause DAO (admin only)
(define-public (toggle-dao-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set dao-active (not (var-get dao-active)))
    (ok (var-get dao-active))
  )
)

;; Read-Only Functions

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if proposal passed
(define-read-only (check-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (let
        (
          (total-power (var-get total-voting-power))
          (quorum-required (/ (* total-power QUORUM-PERCENTAGE) u100))
          (approval-required (/ (* (get total-votes proposal) APPROVAL-THRESHOLD) u100))
          (quorum-met (>= (get total-votes proposal) quorum-required))
          (approved (>= (get yes-votes proposal) approval-required))
          (voting-ended (> stacks-block-height (get end-block proposal)))
        )
        (ok {
          proposal-id: proposal-id,
          voting-ended: voting-ended,
          quorum-met: quorum-met,
          approved: approved,
          can-execute: (and voting-ended quorum-met approved (not (get executed proposal)))
        })
      )
    ERR-PROPOSAL-NOT-FOUND
  )
)

;; Get DAO statistics
(define-read-only (get-dao-stats)
  (ok {
    total-members: (var-get total-members),
    total-voting-power: (var-get total-voting-power),
    treasury-balance: (var-get treasury-balance),
    total-proposals: (var-get proposal-counter),
    total-retreats-funded: (var-get total-retreats-funded),
    dao-active: (var-get dao-active)
  })
)

;; Get proposal execution details
(define-read-only (get-proposal-execution (proposal-id uint))
  (map-get? proposal-executions proposal-id)
)

;; Get retreat completion details
(define-read-only (get-retreat-completion (proposal-id uint))
  (map-get? retreat-completions proposal-id)
)

;; Check if user is member
(define-read-only (is-member (user principal))
  (match (map-get? members user)
    member (ok (get active member))
    (ok false)
  )
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

;; Calculate voting power percentage
(define-read-only (get-voting-power-percentage (member principal))
  (match (map-get? members member)
    member-data
      (let
        (
          (member-power (get voting-power member-data))
          (total-power (var-get total-voting-power))
        )
        (if (> total-power u0)
          (ok (/ (* member-power u100) total-power))
          (ok u0)
        )
      )
    ERR-NOT-MEMBER
  )
)

