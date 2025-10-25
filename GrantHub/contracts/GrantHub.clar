;; GrantHub - Quadratic Funding Platform
;; A decentralized quadratic funding protocol on Stacks

;; Constants
(define-constant contract-deployer tx-sender)
(define-constant err-deployer-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-cycle-not-active (err u104))
(define-constant err-cycle-ended (err u105))
(define-constant err-already-contributed (err u106))
(define-constant err-unauthorized (err u107))

;; Data Variables
(define-data-var cycle-counter uint u0)
(define-data-var platform-fee-basis-points uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map funding-cycles
  uint
  {
    label: (string-ascii 50),
    info: (string-ascii 500),
    coordinator: principal,
    pool-balance: uint,
    total-contributions: uint,
    begin-block: uint,
    finish-block: uint,
    live: bool,
    closed: bool
  }
)

(define-map projects
  { cycle-id: uint, project-id: uint }
  {
    recipient: principal,
    label: (string-ascii 50),
    info: (string-ascii 500),
    total-received: uint,
    contributor-count: uint,
    live: bool
  }
)

(define-map project-counter
  uint
  uint
)

(define-map contribution-records
  { cycle-id: uint, project-id: uint, contributor: principal }
  {
    value: uint,
    block: uint
  }
)

(define-map project-contributors
  { cycle-id: uint, project-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-funding-cycle (cycle-id uint))
  (map-get? funding-cycles cycle-id)
)

(define-read-only (get-project (cycle-id uint) (project-id uint))
  (map-get? projects { cycle-id: cycle-id, project-id: project-id })
)

(define-read-only (get-contribution-record (cycle-id uint) (project-id uint) (contributor principal))
  (map-get? contribution-records { cycle-id: cycle-id, project-id: project-id, contributor: contributor })
)

(define-read-only (get-cycle-counter)
  (var-get cycle-counter)
)

(define-read-only (get-project-count (cycle-id uint))
  (default-to u0 (map-get? project-counter cycle-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common contributor count values
(define-read-only (calculate-square-root (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate pool distribution for a project using quadratic formula
(define-read-only (calculate-pool-distribution (cycle-id uint) (project-id uint))
  (let
    (
      (cycle-info (unwrap! (get-funding-cycle cycle-id) u0))
      (project-info (unwrap! (get-project cycle-id project-id) u0))
      (available-pool (get pool-balance cycle-info))
      (num-contributors (get contributor-count project-info))
    )
    ;; Quadratic funding formula: sqrt(contributor-count) * base-amount
    ;; In production, calculate sum of sqrt of individual contributions
    (if (> num-contributors u0)
      (* (calculate-square-root num-contributors) u1000000) ;; 1 STX per sqrt of contributors
      u0
    )
  )
)

;; Public functions

;; Initialize a new funding cycle
(define-public (initialize-funding-cycle 
  (label (string-ascii 50))
  (info (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-cycle-id (+ (var-get cycle-counter) u1))
      (begin-block stacks-block-height)
      (finish-block (+ stacks-block-height duration-blocks))
    )
    (map-set funding-cycles new-cycle-id {
      label: label,
      info: info,
      coordinator: tx-sender,
      pool-balance: u0,
      total-contributions: u0,
      begin-block: begin-block,
      finish-block: finish-block,
      live: true,
      closed: false
    })
    (var-set cycle-counter new-cycle-id)
    (map-set project-counter new-cycle-id u0)
    (ok new-cycle-id)
  )
)

;; Contribute to pool balance
(define-public (contribute-to-pool (cycle-id uint) (amount uint))
  (let
    (
      (cycle-info (unwrap! (get-funding-cycle cycle-id) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set funding-cycles cycle-id
      (merge cycle-info { pool-balance: (+ (get pool-balance cycle-info) amount) })
    )
    (ok true)
  )
)

;; Add a project to a funding cycle
(define-public (add-project
  (cycle-id uint)
  (label (string-ascii 50))
  (info (string-ascii 500)))
  (let
    (
      (cycle-info (unwrap! (get-funding-cycle cycle-id) err-not-found))
      (current-project-count (get-project-count cycle-id))
      (new-project-id (+ current-project-count u1))
    )
    (asserts! (get live cycle-info) err-cycle-not-active)
    (asserts! (< stacks-block-height (get finish-block cycle-info)) err-cycle-ended)
    
    (map-set projects 
      { cycle-id: cycle-id, project-id: new-project-id }
      {
        recipient: tx-sender,
        label: label,
        info: info,
        total-received: u0,
        contributor-count: u0,
        live: true
      }
    )
    (map-set project-counter cycle-id new-project-id)
    (ok new-project-id)
  )
)

;; Support a project with a contribution
(define-public (support-project (cycle-id uint) (project-id uint) (amount uint))
  (let
    (
      (cycle-info (unwrap! (get-funding-cycle cycle-id) err-not-found))
      (project-info (unwrap! (get-project cycle-id project-id) err-not-found))
      (existing-contribution (get-contribution-record cycle-id project-id tx-sender))
    )
    (asserts! (get live cycle-info) err-cycle-not-active)
    (asserts! (>= stacks-block-height (get begin-block cycle-info)) err-cycle-not-active)
    (asserts! (< stacks-block-height (get finish-block cycle-info)) err-cycle-ended)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none existing-contribution) err-already-contributed)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record contribution
    (map-set contribution-records
      { cycle-id: cycle-id, project-id: project-id, contributor: tx-sender }
      { value: amount, block: stacks-block-height }
    )
    
    ;; Update project stats
    (map-set projects
      { cycle-id: cycle-id, project-id: project-id }
      (merge project-info {
        total-received: (+ (get total-received project-info) amount),
        contributor-count: (+ (get contributor-count project-info) u1)
      })
    )
    
    ;; Update cycle stats
    (map-set funding-cycles cycle-id
      (merge cycle-info {
        total-contributions: (+ (get total-contributions cycle-info) amount)
      })
    )
    
    (ok true)
  )
)

;; Close funding cycle and enable payouts
(define-public (close-funding-cycle (cycle-id uint))
  (let
    (
      (cycle-info (unwrap! (get-funding-cycle cycle-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get coordinator cycle-info)) err-unauthorized)
    (asserts! (>= stacks-block-height (get finish-block cycle-info)) err-cycle-not-active)
    (asserts! (not (get closed cycle-info)) err-already-exists)
    
    (map-set funding-cycles cycle-id
      (merge cycle-info { closed: true, live: false })
    )
    (ok true)
  )
)

;; Claim payout (for project recipients after cycle closes)
(define-public (claim-payout (cycle-id uint) (project-id uint))
  (let
    (
      (cycle-info (unwrap! (get-funding-cycle cycle-id) err-not-found))
      (project-info (unwrap! (get-project cycle-id project-id) err-not-found))
      (pool-distribution (calculate-pool-distribution cycle-id project-id))
      (final-payout (+ (get total-received project-info) pool-distribution))
    )
    (asserts! (is-eq tx-sender (get recipient project-info)) err-unauthorized)
    (asserts! (get closed cycle-info) err-cycle-not-active)
    
    ;; Transfer funds from contract to project recipient
    (try! (as-contract (stx-transfer? final-payout tx-sender (get recipient project-info))))
    
    ;; Mark project as inactive
    (map-set projects
      { cycle-id: cycle-id, project-id: project-id }
      (merge project-info { live: false })
    )
    
    (ok final-payout)
  )
)

;; Admin function to adjust platform fee
(define-public (adjust-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-deployer) err-deployer-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-basis-points new-fee)
    (ok true)
  )
)