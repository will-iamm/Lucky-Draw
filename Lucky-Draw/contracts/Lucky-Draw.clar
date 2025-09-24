;; Lucky Draw - Skill-based Lottery Contract
;; A lottery system that combines luck with educational skill challenges

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-LOTTERY-NOT-ACTIVE (err u403))
(define-constant ERR-ALREADY-PARTICIPATED (err u404))
(define-constant ERR-INVALID-ANSWER (err u405))
(define-constant ERR-LOTTERY-ENDED (err u406))
(define-constant ERR-NO-PARTICIPANTS (err u407))

;; Data Variables
(define-data-var lottery-active bool false)
(define-data-var current-round uint u0)
(define-data-var entry-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var prize-pool uint u0)
(define-data-var current-question-id uint u0)
(define-data-var total-participants uint u0)

;; Data Maps for winner tracking
(define-map round-participants
  { round-id: uint }
  { participant-list: (list 100 principal) }
)
(define-map lottery-rounds 
  { round-id: uint }
  {
    question: (string-ascii 200),
    correct-answer: (string-ascii 50),
    start-block: uint,
    end-block: uint,
    winner: (optional principal),
    total-prize: uint
  }
)

(define-map participants
  { round-id: uint, participant: principal }
  {
    answer: (string-ascii 50),
    entry-block: uint,
    is-correct: bool
  }
)

(define-map user-stats
  { user: principal }
  {
    total-entries: uint,
    correct-answers: uint,
    total-winnings: uint
  }
)

;; Questions pool for educational component
(define-map questions
  { question-id: uint }
  {
    question: (string-ascii 200),
    correct-answer: (string-ascii 50),
    category: (string-ascii 30)
  }
)

;; Read-only functions
(define-read-only (get-lottery-status)
  {
    active: (var-get lottery-active),
    current-round: (var-get current-round),
    entry-fee: (var-get entry-fee),
    prize-pool: (var-get prize-pool),
    total-participants: (var-get total-participants)
  }
)

(define-read-only (get-round-info (round-id uint))
  (map-get? lottery-rounds { round-id: round-id })
)

(define-read-only (get-participant-info (round-id uint) (participant principal))
  (map-get? participants { round-id: round-id, participant: participant })
)

(define-read-only (get-user-stats (user principal))
  (default-to 
    { total-entries: u0, correct-answers: u0, total-winnings: u0 }
    (map-get? user-stats { user: user })
  )
)

(define-read-only (get-question (question-id uint))
  (map-get? questions { question-id: question-id })
)

;; Helper function to add participant to round
(define-private (add-participant-to-round (round-id uint) (participant principal))
  (let (
    (current-list (default-to 
                   (list) 
                   (get participant-list (map-get? round-participants { round-id: round-id }))))
  )
    (map-set round-participants
      { round-id: round-id }
      { participant-list: (unwrap! (as-max-len? (append current-list participant) u100) false) }
    )
  )
)

;; Helper function to get participant by index
(define-private (get-participant-at-index (round-id uint) (index uint))
  (let (
    (participant-list (default-to 
                       (list) 
                       (get participant-list (map-get? round-participants { round-id: round-id }))))
  )
    (element-at participant-list index)
  )
)
(define-private (update-user-stats (user principal) (is-correct bool) (winnings uint))
  (let (
    (current-stats (get-user-stats user))
  )
    (map-set user-stats
      { user: user }
      {
        total-entries: (+ (get total-entries current-stats) u1),
        correct-answers: (if is-correct 
                          (+ (get correct-answers current-stats) u1)
                          (get correct-answers current-stats)),
        total-winnings: (+ (get total-winnings current-stats) winnings)
      }
    )
  )
)

(define-private (select-winner (round-id uint))
  (let (
    (participants-count (var-get total-participants))
  )
    (if (> participants-count u0)
      ;; Simple pseudo-random selection based on block height and round
      (mod (+ stacks-block-height round-id) participants-count)
      u0
    )
  )
)

;; Public functions

;; Initialize questions (only contract owner)
(define-public (add-question (question-id uint) (question (string-ascii 200)) 
                           (answer (string-ascii 50)) (category (string-ascii 30)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set questions
      { question-id: question-id }
      {
        question: question,
        correct-answer: answer,
        category: category
      }
    ))
  )
)

;; Start a new lottery round (only contract owner)
(define-public (start-lottery (question-id uint) (duration-blocks uint))
  (let (
    (new-round (+ (var-get current-round) u1))
    (question-data (unwrap! (get-question question-id) ERR-INVALID-ANSWER))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (var-get lottery-active)) ERR-LOTTERY-NOT-ACTIVE)
    
    (map-set lottery-rounds
      { round-id: new-round }
      {
        question: (get question question-data),
        correct-answer: (get correct-answer question-data),
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration-blocks),
        winner: none,
        total-prize: u0
      }
    )
    
    (var-set current-round new-round)
    (var-set lottery-active true)
    (var-set total-participants u0)
    (var-set prize-pool u0)
    (ok new-round)
  )
)

;; Participate in lottery by answering question
(define-public (participate (answer (string-ascii 50)))
  (let (
    (round-id (var-get current-round))
    (fee (var-get entry-fee))
    (round-info (unwrap! (get-round-info round-id) ERR-LOTTERY-NOT-ACTIVE))
  )
    (asserts! (var-get lottery-active) ERR-LOTTERY-NOT-ACTIVE)
    (asserts! (< stacks-block-height (get end-block round-info)) ERR-LOTTERY-ENDED)
    (asserts! (is-none (get-participant-info round-id tx-sender)) ERR-ALREADY-PARTICIPATED)
    
    ;; Transfer entry fee to contract
    (try! (stx-transfer? fee tx-sender (as-contract tx-sender)))
    
    ;; Check if answer is correct
    (let (
      (is-correct (is-eq answer (get correct-answer round-info)))
    )
      ;; Record participation
      (map-set participants
        { round-id: round-id, participant: tx-sender }
        {
          answer: answer,
          entry-block: stacks-block-height,
          is-correct: is-correct
        }
      )
      
      ;; Update stats
      (update-user-stats tx-sender is-correct u0)
      
      ;; Update totals
      (var-set total-participants (+ (var-get total-participants) u1))
      (var-set prize-pool (+ (var-get prize-pool) fee))
      
      ;; Add participant to round list
      (add-participant-to-round round-id tx-sender)
      
      (ok is-correct)
    )
  )
)

;; End lottery and select winner (only contract owner)
(define-public (end-lottery)
  (let (
    (round-id (var-get current-round))
    (round-info (unwrap! (get-round-info round-id) ERR-LOTTERY-NOT-ACTIVE))
    (current-prize (var-get prize-pool))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get lottery-active) ERR-LOTTERY-NOT-ACTIVE)
    (asserts! (>= stacks-block-height (get end-block round-info)) ERR-LOTTERY-ENDED)
    
    (if (> (var-get total-participants) u0)
      (let (
        ;; Select winner using pseudo-random method
        (winner-index (select-winner round-id))
        (winner-principal (unwrap! (get-participant-at-index round-id winner-index) ERR-NO-PARTICIPANTS))
        ;; Calculate prizes: 80% to winner, 20% stays for next round
        (winner-prize (/ (* current-prize u80) u100))
        (remaining-prize (- current-prize winner-prize))
      )
        ;; Update round info with winner and prize
        (map-set lottery-rounds
          { round-id: round-id }
          (merge round-info { 
            winner: (some winner-principal), 
            total-prize: winner-prize 
          })
        )
        
        ;; Transfer prize to winner
        (try! (as-contract (stx-transfer? winner-prize tx-sender winner-principal)))
        
        ;; Update winner stats
        (update-user-stats winner-principal false winner-prize)
        
        ;; Reset for next round
        (var-set lottery-active false)
        (var-set prize-pool remaining-prize)
        
        (ok winner-prize)
      )
      (begin
        ;; No participants, just end the lottery
        (var-set lottery-active false)
        (ok u0)
      )
    )
  )
)

;; Emergency functions (only contract owner)
(define-public (set-entry-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set entry-fee new-fee)
    (ok true)
  )
)

(define-public (emergency-stop)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set lottery-active false)
    (ok true)
  )
)

;; Initialize contract with sample questions
(begin
  ;; Add some sample educational questions
  (unwrap! (add-question u1 "What is the capital of France?" "Paris" "Geography") (err u0))
  (unwrap! (add-question u2 "What is 2 + 2?" "4" "Mathematics") (err u0))
  (unwrap! (add-question u3 "Who wrote Romeo and Juliet?" "Shakespeare" "Literature") (err u0))
  (unwrap! (add-question u4 "What is the largest planet?" "Jupiter" "Science") (err u0))
  (unwrap! (add-question u5 "In what year did WWI end?" "1918" "History") (err u0))
)