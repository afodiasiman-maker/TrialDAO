;; TrialDAO - Decentralized Clinical Trial Governance
;; A comprehensive smart contract for managing clinical trials through community governance

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TRIAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-INVALID-PARTICIPANT (err u105))
(define-constant ERR-TRIAL-NOT-APPROVED (err u106))
(define-constant ERR-MILESTONE-NOT-FOUND (err u107))
(define-constant ERR-INVALID-STATUS (err u108))
(define-constant ERR-ALREADY-REGISTERED (err u109))

;; Contract constants
(define-constant VOTING-PERIOD u144) ;; 1 day in blocks
(define-constant MIN-VOTING-POWER u1000000) ;; Minimum STX for voting (1 STX)
(define-constant APPROVAL-THRESHOLD u60) ;; 60% approval needed

;; Data variables
(define-data-var trial-id-nonce uint u0)
(define-data-var contract-owner principal tx-sender)

;; Trial status options
(define-constant STATUS-PROPOSED u0)
(define-constant STATUS-VOTING u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-ACTIVE u3)
(define-constant STATUS-COMPLETED u4)
(define-constant STATUS-REJECTED u5)

;; Data structures
(define-map trials uint {
    researcher: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-participants: uint,
    funding-required: uint,
    status: uint,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    voting-ends-at: uint,
    participants-registered: uint,
    milestones-completed: uint,
    total-milestones: uint
})

(define-map votes { trial-id: uint, voter: principal } {
    vote-for: bool,
    voting-power: uint,
    timestamp: uint
})

(define-map participants { trial-id: uint, participant: principal } {
    registered-at: uint,
    status: (string-ascii 50),
    completion-status: bool
})

(define-map milestones { trial-id: uint, milestone-id: uint } {
    title: (string-ascii 100),
    description: (string-ascii 300),
    target-date: uint,
    completed: bool,
    completed-at: (optional uint)
})

(define-map researcher-trials principal (list 50 uint))
(define-map participant-trials principal (list 20 uint))
(define-map trial-funding uint uint)

;; Public functions

;; Propose a new clinical trial
(define-public (propose-trial (title (string-ascii 100)) 
                             (description (string-ascii 500))
                             (target-participants uint)
                             (funding-required uint)
                             (total-milestones uint))
    (let ((trial-id (+ (var-get trial-id-nonce) u1))
          (current-block stacks-block-height))
        (asserts! (> target-participants u0) ERR-INVALID-STATUS)
        (asserts! (> funding-required u0) ERR-INSUFFICIENT-FUNDS)
        (asserts! (> total-milestones u0) ERR-INVALID-STATUS)
        
        ;; Create trial record
        (map-set trials trial-id {
            researcher: tx-sender,
            title: title,
            description: description,
            target-participants: target-participants,
            funding-required: funding-required,
            status: STATUS-VOTING,
            votes-for: u0,
            votes-against: u0,
            created-at: current-block,
            voting-ends-at: (+ current-block VOTING-PERIOD),
            participants-registered: u0,
            milestones-completed: u0,
            total-milestones: total-milestones
        })
        
        ;; Update researcher's trials list
        (map-set researcher-trials tx-sender 
            (unwrap-panic (as-max-len? (append (default-to (list) (map-get? researcher-trials tx-sender)) trial-id) u50)))
        
        ;; Initialize funding tracking
        (map-set trial-funding trial-id u0)
        
        ;; Update trial ID counter
        (var-set trial-id-nonce trial-id)
        
        (ok trial-id)))

;; Vote on a trial proposal
(define-public (vote-on-proposal (trial-id uint) (vote-for bool))
    (let ((trial (unwrap! (map-get? trials trial-id) ERR-TRIAL-NOT-FOUND))
          (voter-balance (stx-get-balance tx-sender))
          (current-block stacks-block-height))
        
        ;; Validate voting conditions
        (asserts! (>= voter-balance MIN-VOTING-POWER) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status trial) STATUS-VOTING) ERR-VOTING-CLOSED)
        (asserts! (<= current-block (get voting-ends-at trial)) ERR-VOTING-CLOSED)
        (asserts! (is-none (map-get? votes { trial-id: trial-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        
        ;; Record vote
        (map-set votes { trial-id: trial-id, voter: tx-sender } {
            vote-for: vote-for,
            voting-power: voter-balance,
            timestamp: current-block
        })
        
        ;; Update trial vote counts
        (map-set trials trial-id 
            (merge trial {
                votes-for: (if vote-for (+ (get votes-for trial) voter-balance) (get votes-for trial)),
                votes-against: (if vote-for (get votes-against trial) (+ (get votes-against trial) voter-balance))
            }))
        
        (ok true)))

;; Finalize voting and determine trial approval
(define-public (finalize-voting (trial-id uint))
    (let ((trial (unwrap! (map-get? trials trial-id) ERR-TRIAL-NOT-FOUND))
          (total-votes (+ (get votes-for trial) (get votes-against trial)))
          (approval-percentage (if (> total-votes u0) 
                                 (/ (* (get votes-for trial) u100) total-votes) 
                                 u0)))
        
        ;; Validate conditions
        (asserts! (is-eq (get status trial) STATUS-VOTING) ERR-INVALID-STATUS)
        (asserts! (> stacks-block-height (get voting-ends-at trial)) ERR-VOTING-CLOSED)
        
        ;; Determine final status
        (let ((final-status (if (>= approval-percentage APPROVAL-THRESHOLD) STATUS-APPROVED STATUS-REJECTED)))
            (map-set trials trial-id (merge trial { status: final-status }))
            (ok final-status))))

;; Register participant for approved trial
(define-public (register-participant (trial-id uint))
    (let ((trial (unwrap! (map-get? trials trial-id) ERR-TRIAL-NOT-FOUND)))
        
        ;; Validate registration conditions
        (asserts! (is-eq (get status trial) STATUS-APPROVED) ERR-TRIAL-NOT-APPROVED)
        (asserts! (< (get participants-registered trial) (get target-participants trial)) ERR-INVALID-PARTICIPANT)
        (asserts! (is-none (map-get? participants { trial-id: trial-id, participant: tx-sender })) ERR-ALREADY-REGISTERED)
        
        ;; Register participant
        (map-set participants { trial-id: trial-id, participant: tx-sender } {
            registered-at: stacks-block-height,
            status: "registered",
            completion-status: false
        })
        
        ;; Update trial participant count
        (let ((new-count (+ (get participants-registered trial) u1)))
            (map-set trials trial-id (merge trial { 
                participants-registered: new-count,
                status: (if (is-eq new-count (get target-participants trial)) STATUS-ACTIVE STATUS-APPROVED)
            }))
            
            ;; Update participant's trials list
            (map-set participant-trials tx-sender 
                (unwrap-panic (as-max-len? (append (default-to (list) (map-get? participant-trials tx-sender)) trial-id) u20)))
            
            (ok true))))

;; Update milestone completion (researcher only)
(define-public (complete-milestone (trial-id uint) (milestone-id uint))
    (let ((trial (unwrap! (map-get? trials trial-id) ERR-TRIAL-NOT-FOUND))
          (milestone (unwrap! (map-get? milestones { trial-id: trial-id, milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND)))
        
        ;; Validate authorization
        (asserts! (is-eq tx-sender (get researcher trial)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get completed milestone)) ERR-INVALID-STATUS)
        
        ;; Mark milestone as completed
        (map-set milestones { trial-id: trial-id, milestone-id: milestone-id } 
            (merge milestone { 
                completed: true,
                completed-at: (some stacks-block-height)
            }))
        
        ;; Update trial milestone count
        (let ((new-completed (+ (get milestones-completed trial) u1)))
            (map-set trials trial-id (merge trial { 
                milestones-completed: new-completed,
                status: (if (is-eq new-completed (get total-milestones trial)) STATUS-COMPLETED STATUS-ACTIVE)
            }))
            
            (ok true))))

;; Add milestone to trial (researcher only)
(define-public (add-milestone (trial-id uint) 
                             (milestone-id uint)
                             (title (string-ascii 100))
                             (description (string-ascii 300))
                             (target-date uint))
    (let ((trial (unwrap! (map-get? trials trial-id) ERR-TRIAL-NOT-FOUND)))
        
        ;; Validate authorization
        (asserts! (is-eq tx-sender (get researcher trial)) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? milestones { trial-id: trial-id, milestone-id: milestone-id })) ERR-INVALID-STATUS)
        
        ;; Add milestone
        (map-set milestones { trial-id: trial-id, milestone-id: milestone-id } {
            title: title,
            description: description,
            target-date: target-date,
            completed: false,
            completed-at: none
        })
        
        (ok true)))

;; Distribute funding (contract owner only)
(define-public (distribute-funding (trial-id uint) (amount uint))
    (let ((trial (unwrap! (map-get? trials trial-id) ERR-TRIAL-NOT-FOUND))
          (current-funding (default-to u0 (map-get? trial-funding trial-id))))
        
        ;; Validate authorization and trial status
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (or (is-eq (get status trial) STATUS-APPROVED) (is-eq (get status trial) STATUS-ACTIVE)) ERR-INVALID-STATUS)
        (asserts! (<= (+ current-funding amount) (get funding-required trial)) ERR-INSUFFICIENT-FUNDS)
        
        ;; Transfer funds to researcher
        (try! (stx-transfer? amount tx-sender (get researcher trial)))
        
        ;; Update funding tracking
        (map-set trial-funding trial-id (+ current-funding amount))
        
        (ok true)))

;; Read-only functions

;; Get trial information
(define-read-only (get-trial-info (trial-id uint))
    (map-get? trials trial-id))

;; Get vote information
(define-read-only (get-vote-info (trial-id uint) (voter principal))
    (map-get? votes { trial-id: trial-id, voter: voter }))

;; Get participant information
(define-read-only (get-participant-info (trial-id uint) (participant principal))
    (map-get? participants { trial-id: trial-id, participant: participant }))

;; Get milestone information
(define-read-only (get-milestone-info (trial-id uint) (milestone-id uint))
    (map-get? milestones { trial-id: trial-id, milestone-id: milestone-id }))

;; Get researcher's trials
(define-read-only (get-researcher-trials (researcher principal))
    (default-to (list) (map-get? researcher-trials researcher)))

;; Get participant's trials
(define-read-only (get-participant-trials (participant principal))
    (default-to (list) (map-get? participant-trials participant)))

;; Get current trial count
(define-read-only (get-trial-count)
    (var-get trial-id-nonce))

;; Get trial funding status
(define-read-only (get-trial-funding (trial-id uint))
    (default-to u0 (map-get? trial-funding trial-id)))

;; Check if user can vote
(define-read-only (can-vote (trial-id uint) (voter principal))
    (let ((trial (map-get? trials trial-id))
          (voter-balance (stx-get-balance voter)))
        (match trial
            some-trial (and 
                (>= voter-balance MIN-VOTING-POWER)
                (is-eq (get status some-trial) STATUS-VOTING)
                (<= stacks-block-height (get voting-ends-at some-trial))
                (is-none (map-get? votes { trial-id: trial-id, voter: voter })))
            false)))

;; Get voting results
(define-read-only (get-voting-results (trial-id uint))
    (match (map-get? trials trial-id)
        some-trial (some {
            votes-for: (get votes-for some-trial),
            votes-against: (get votes-against some-trial),
            total-votes: (+ (get votes-for some-trial) (get votes-against some-trial)),
            status: (get status some-trial)
        })
        none))

