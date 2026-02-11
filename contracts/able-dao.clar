;; AbleDAO - Blockchain Disability Grant Distribution Smart Contract
;; This contract automates the distribution of disability grants through a DAO structure

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-admin (err u101))
(define-constant err-invalid-application (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-not-found (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-not-approved (err u107))
(define-constant err-already-claimed (err u108))
(define-constant err-cooldown-active (err u109))
(define-constant err-invalid-vote (err u110))
(define-constant err-proposal-closed (err u111))
(define-constant err-limit-exceeded (err u112))

;; Grant type constants
(define-constant grant-type-medical u1)
(define-constant grant-type-education u2)
(define-constant grant-type-employment u3)
(define-constant grant-type-housing u4)
(define-constant grant-type-emergency u5)

;; Application status constants
(define-constant status-pending u0)
(define-constant status-under-review u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-disbursed u4)

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var total-grants-disbursed uint u0)
(define-data-var application-counter uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var admin-count uint u1)
(define-data-var min-approval-count uint u2)

;; Maximum grant amounts per type (in micro-STX)
(define-data-var max-grant-medical uint u50000000000) ;; 50,000 STX
(define-data-var max-grant-education uint u30000000000) ;; 30,000 STX
(define-data-var max-grant-employment uint u20000000000) ;; 20,000 STX
(define-data-var max-grant-housing uint u40000000000) ;; 40,000 STX
(define-data-var max-grant-emergency uint u15000000000) ;; 15,000 STX

;; Cooldown period in blocks (approx 30 days)
(define-data-var application-cooldown-blocks uint u4320)

;; Data Maps

;; Administrator management
(define-map administrators principal bool)

;; Grant applications
(define-map grant-applications
  uint
  {
    applicant: principal,
    grant-type: uint,
    amount-requested: uint,
    status: uint,
    application-block: uint,
    review-notes: (string-utf8 256),
    approvals: uint,
    disbursement-block: uint
  }
)

;; Recipient profiles
(define-map recipients
  principal
  {
    total-received: uint,
    grant-count: uint,
    last-application-block: uint,
    is-active: bool,
    verification-status: bool
  }
)

;; Proposal system
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    proposal-type: uint,
    yes-votes: uint,
    no-votes: uint,
    created-at: uint,
    voting-ends-at: uint,
    executed: bool
  }
)

;; Voting records
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Application approvals tracking
(define-map application-approvals
  { application-id: uint, admin: principal }
  bool
)

;; Grant disbursement history
(define-map disbursement-history
  uint
  {
    recipient: principal,
    amount: uint,
    grant-type: uint,
    disbursed-at: uint,
    disbursed-by: principal
  }
)

;; Initialize contract owner as first admin
(map-set administrators contract-owner true)

;; Administrative Functions

;; Add a new administrator
(define-public (add-administrator (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? administrators new-admin)) err-already-exists)
    (map-set administrators new-admin true)
    (var-set admin-count (+ (var-get admin-count) u1))
    (ok true)
  )
)

;; Remove an administrator
(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq admin contract-owner)) err-owner-only)
    (asserts! (is-some (map-get? administrators admin)) err-not-found)
    (map-delete administrators admin)
    (var-set admin-count (- (var-get admin-count) u1))
    (ok true)
  )
)

;; Fund the treasury
(define-public (fund-treasury (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Grant Application Functions

;; Submit a grant application
(define-public (apply-for-grant (grant-type uint) (amount-requested uint) (notes (string-utf8 256)))
  (let
    (
      (application-id (+ (var-get application-counter) u1))
      (recipient-data (default-to
        { total-received: u0, grant-count: u0, last-application-block: u0, is-active: true, verification-status: false }
        (map-get? recipients tx-sender)
      ))
      (max-amount (get-max-grant-amount grant-type))
    )
    (asserts! (and (>= grant-type grant-type-medical) (<= grant-type grant-type-emergency)) err-invalid-application)
    (asserts! (> amount-requested u0) err-invalid-amount)
    (asserts! (<= amount-requested max-amount) err-limit-exceeded)
    (asserts! (>= stacks-block-height (+ (get last-application-block recipient-data) (var-get application-cooldown-blocks))) err-cooldown-active)
    
    (map-set grant-applications application-id
      {
        applicant: tx-sender,
        grant-type: grant-type,
        amount-requested: amount-requested,
        status: status-pending,
        application-block: stacks-block-height,
        review-notes: notes,
        approvals: u0,
        disbursement-block: u0
      }
    )
    
    (map-set recipients tx-sender
      (merge recipient-data { last-application-block: stacks-block-height })
    )
    
    (var-set application-counter application-id)
    (ok application-id)
  )
)

;; Approve a grant application (requires multiple admin approvals)
(define-public (approve-application (application-id uint))
  (let
    (
      (application (unwrap! (map-get? grant-applications application-id) err-not-found))
      (approval-key { application-id: application-id, admin: tx-sender })
      (already-approved (default-to false (map-get? application-approvals approval-key)))
      (new-approval-count (+ (get approvals application) u1))
    )
    (asserts! (default-to false (map-get? administrators tx-sender)) err-not-admin)
    (asserts! (is-eq (get status application) status-pending) err-invalid-application)
    (asserts! (not already-approved) err-already-exists)
    
    (map-set application-approvals approval-key true)
    
    (if (>= new-approval-count (var-get min-approval-count))
      (map-set grant-applications application-id
        (merge application { status: status-approved, approvals: new-approval-count })
      )
      (map-set grant-applications application-id
        (merge application { approvals: new-approval-count })
      )
    )
    (ok true)
  )
)

;; Reject a grant application
(define-public (reject-application (application-id uint) (reason (string-utf8 256)))
  (let
    (
      (application (unwrap! (map-get? grant-applications application-id) err-not-found))
    )
    (asserts! (default-to false (map-get? administrators tx-sender)) err-not-admin)
    (asserts! (is-eq (get status application) status-pending) err-invalid-application)
    
    (map-set grant-applications application-id
      (merge application { status: status-rejected, review-notes: reason })
    )
    (ok true)
  )
)

;; Disburse approved grant
(define-public (disburse-grant (application-id uint))
  (let
    (
      (application (unwrap! (map-get? grant-applications application-id) err-not-found))
      (applicant (get applicant application))
      (amount (get amount-requested application))
      (recipient-data (default-to
        { total-received: u0, grant-count: u0, last-application-block: u0, is-active: true, verification-status: false }
        (map-get? recipients applicant)
      ))
    )
    (asserts! (default-to false (map-get? administrators tx-sender)) err-not-admin)
    (asserts! (is-eq (get status application) status-approved) err-not-approved)
    (asserts! (>= (var-get treasury-balance) amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender applicant)))
    
    (map-set grant-applications application-id
      (merge application { status: status-disbursed, disbursement-block: stacks-block-height })
    )
    
    (map-set recipients applicant
      {
        total-received: (+ (get total-received recipient-data) amount),
        grant-count: (+ (get grant-count recipient-data) u1),
        last-application-block: (get last-application-block recipient-data),
        is-active: true,
        verification-status: (get verification-status recipient-data)
      }
    )
    
    (map-set disbursement-history (var-get total-grants-disbursed)
      {
        recipient: applicant,
        amount: amount,
        grant-type: (get grant-type application),
        disbursed-at: stacks-block-height,
        disbursed-by: tx-sender
      }
    )
    
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (var-set total-grants-disbursed (+ (var-get total-grants-disbursed) u1))
    (ok true)
  )
)

;; Governance Functions

;; Create a new proposal
(define-public (create-proposal (title (string-utf8 100)) (description (string-utf8 500)) (proposal-type uint) (voting-period uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
    )
    (asserts! (default-to false (map-get? administrators tx-sender)) err-not-admin)
    (asserts! (> voting-period u0) err-invalid-application)
    
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        yes-votes: u0,
        no-votes: u0,
        created-at: stacks-block-height,
        voting-ends-at: (+ stacks-block-height voting-period),
        executed: false
      }
    )
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool) (weight uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (vote-key { proposal-id: proposal-id, voter: tx-sender })
      (existing-vote (map-get? votes vote-key))
    )
    (asserts! (default-to false (map-get? administrators tx-sender)) err-not-admin)
    (asserts! (< stacks-block-height (get voting-ends-at proposal)) err-proposal-closed)
    (asserts! (is-none existing-vote) err-already-exists)
    (asserts! (> weight u0) err-invalid-vote)
    
    (map-set votes vote-key { vote: vote, weight: weight })
    
    (if vote
      (map-set proposals proposal-id
        (merge proposal { yes-votes: (+ (get yes-votes proposal) weight) })
      )
      (map-set proposals proposal-id
        (merge proposal { no-votes: (+ (get no-votes proposal) weight) })
      )
    )
    (ok true)
  )
)

;; Update recipient verification status
(define-public (update-verification-status (recipient principal) (status bool))
  (let
    (
      (recipient-data (default-to
        { total-received: u0, grant-count: u0, last-application-block: u0, is-active: true, verification-status: false }
        (map-get? recipients recipient)
      ))
    )
    (asserts! (default-to false (map-get? administrators tx-sender)) err-not-admin)
    
    (map-set recipients recipient
      (merge recipient-data { verification-status: status })
    )
    (ok true)
  )
)

;; Update max grant amounts
(define-public (update-max-grant-amount (grant-type uint) (new-max uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-max u0) err-invalid-amount)
    
    (if (is-eq grant-type grant-type-medical)
      (begin (var-set max-grant-medical new-max) (ok true))
      (if (is-eq grant-type grant-type-education)
        (begin (var-set max-grant-education new-max) (ok true))
        (if (is-eq grant-type grant-type-employment)
          (begin (var-set max-grant-employment new-max) (ok true))
          (if (is-eq grant-type grant-type-housing)
            (begin (var-set max-grant-housing new-max) (ok true))
            (if (is-eq grant-type grant-type-emergency)
              (begin (var-set max-grant-emergency new-max) (ok true))
              err-invalid-application
            )
          )
        )
      )
    )
  )
)

;; Read-only Functions

;; Get grant application details
(define-read-only (get-grant-application (application-id uint))
  (map-get? grant-applications application-id)
)

;; Get recipient information
(define-read-only (get-recipient-info (recipient principal))
  (map-get? recipients recipient)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

;; Get total grants disbursed
(define-read-only (get-total-grants-disbursed)
  (ok (var-get total-grants-disbursed))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Check if address is administrator
(define-read-only (is-administrator (address principal))
  (default-to false (map-get? administrators address))
)

;; Get application counter
(define-read-only (get-application-counter)
  (ok (var-get application-counter))
)

;; Get proposal counter
(define-read-only (get-proposal-counter)
  (ok (var-get proposal-counter))
)

;; Get disbursement history
(define-read-only (get-disbursement-record (record-id uint))
  (map-get? disbursement-history record-id)
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get max grant amount by type
(define-read-only (get-max-grant-amount (grant-type uint))
  (if (is-eq grant-type grant-type-medical)
    (var-get max-grant-medical)
    (if (is-eq grant-type grant-type-education)
      (var-get max-grant-education)
      (if (is-eq grant-type grant-type-employment)
        (var-get max-grant-employment)
        (if (is-eq grant-type grant-type-housing)
          (var-get max-grant-housing)
          (if (is-eq grant-type grant-type-emergency)
            (var-get max-grant-emergency)
            u0
          )
        )
      )
    )
  )
)

;; Get cooldown period
(define-read-only (get-cooldown-period)
  (ok (var-get application-cooldown-blocks))
)

;; Get minimum approval count
(define-read-only (get-min-approval-count)
  (ok (var-get min-approval-count))
)

;; Check if application has admin approval
(define-read-only (has-admin-approved (application-id uint) (admin principal))
  (default-to false (map-get? application-approvals { application-id: application-id, admin: admin }))
)

;; title: able-dao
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

