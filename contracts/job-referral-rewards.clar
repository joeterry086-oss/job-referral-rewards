;; Job Referral Rewards Platform
;; A decentralized platform for rewarding successful job referrals with tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-job-not-found (err u101))
(define-constant err-referral-not-found (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-insufficient-reward (err u104))
(define-constant err-duplicate-referral (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-invalid-params (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-job-closed (err u109))
(define-constant err-not-verified (err u110))
(define-constant err-already-claimed (err u111))

(define-constant min-reward-amount u1000)
(define-constant max-title-length u100)
(define-constant max-description-length u500)
(define-constant max-candidate-name-length u100)
(define-constant platform-fee-percentage u5) ;; 5% platform fee

;; Job status types
(define-constant status-active u1)
(define-constant status-paused u2)
(define-constant status-closed u3)

;; Referral status types
(define-constant referral-pending u1)
(define-constant referral-verified u2)
(define-constant referral-rejected u3)

;; Data Variables
(define-data-var job-id-nonce uint u0)
(define-data-var referral-id-nonce uint u0)
(define-data-var total-jobs-created uint u0)
(define-data-var total-referrals-submitted uint u0)
(define-data-var total-hires-verified uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var platform-fees-accumulated uint u0)
(define-data-var current-platform-fee uint u5)

;; Data Maps
(define-map job-postings
  uint
  {
    employer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    reward-amount: uint,
    status: uint,
    created-at: uint,
    total-referrals: uint,
    successful-hires: uint,
    reward-pool: uint
  }
)

(define-map referrals
  uint
  {
    job-id: uint,
    referrer: principal,
    candidate-name: (string-utf8 100),
    candidate-contact: (string-utf8 100),
    submitted-at: uint,
    status: uint,
    verified-at: (optional uint),
    reward-claimed: bool,
    reward-amount: uint
  }
)

(define-map user-referral-stats
  principal
  {
    total-referrals: uint,
    successful-hires: uint,
    total-rewards: uint,
    active-referrals: uint
  }
)

(define-map employer-stats
  principal
  {
    total-jobs-posted: uint,
    total-hires-made: uint,
    total-rewards-paid: uint,
    active-jobs: uint
  }
)

(define-map referral-lookup
  { job-id: uint, candidate-contact: (string-utf8 100) }
  uint
)

;; Private Functions

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get current-platform-fee)) u100)
)

(define-private (calculate-referrer-reward (amount uint))
  (- amount (calculate-platform-fee amount))
)

(define-private (is-valid-string (str (string-utf8 500)) (max-len uint))
  (and
    (> (len str) u0)
    (<= (len str) max-len)
  )
)

(define-private (increment-job-nonce)
  (let ((current-id (var-get job-id-nonce)))
    (var-set job-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (increment-referral-nonce)
  (let ((current-id (var-get referral-id-nonce)))
    (var-set referral-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (update-user-stats (user principal) (referrals-delta uint) (hires-delta uint) (rewards-delta uint) (active-delta int))
  (let (
    (current-stats (default-to 
      { total-referrals: u0, successful-hires: u0, total-rewards: u0, active-referrals: u0 }
      (map-get? user-referral-stats user)
    ))
  )
    (map-set user-referral-stats user {
      total-referrals: (+ (get total-referrals current-stats) referrals-delta),
      successful-hires: (+ (get successful-hires current-stats) hires-delta),
      total-rewards: (+ (get total-rewards current-stats) rewards-delta),
      active-referrals: (if (>= active-delta 0)
        (+ (get active-referrals current-stats) (to-uint active-delta))
        (- (get active-referrals current-stats) (to-uint (* active-delta -1)))
      )
    })
  )
)

(define-private (update-employer-stats (employer principal) (jobs-delta uint) (hires-delta uint) (rewards-delta uint) (active-delta int))
  (let (
    (current-stats (default-to 
      { total-jobs-posted: u0, total-hires-made: u0, total-rewards-paid: u0, active-jobs: u0 }
      (map-get? employer-stats employer)
    ))
  )
    (map-set employer-stats employer {
      total-jobs-posted: (+ (get total-jobs-posted current-stats) jobs-delta),
      total-hires-made: (+ (get total-hires-made current-stats) hires-delta),
      total-rewards-paid: (+ (get total-rewards-paid current-stats) rewards-delta),
      active-jobs: (if (>= active-delta 0)
        (+ (get active-jobs current-stats) (to-uint active-delta))
        (- (get active-jobs current-stats) (to-uint (* active-delta -1)))
      )
    })
  )
)

;; Public Functions

(define-public (create-job-posting (title (string-utf8 100)) (description (string-utf8 500)) (reward-amount uint))
  (let (
    (new-job-id (increment-job-nonce))
  )
    (asserts! (is-valid-string title max-title-length) err-invalid-params)
    (asserts! (is-valid-string description max-description-length) err-invalid-params)
    (asserts! (>= reward-amount min-reward-amount) err-insufficient-reward)
    
    (map-set job-postings new-job-id {
      employer: tx-sender,
      title: title,
      description: description,
      reward-amount: reward-amount,
      status: status-active,
      created-at: burn-block-height,
      total-referrals: u0,
      successful-hires: u0,
      reward-pool: reward-amount
    })
    
    (var-set total-jobs-created (+ (var-get total-jobs-created) u1))
    (update-employer-stats tx-sender u1 u0 u0 1)
    
    (ok new-job-id)
  )
)

(define-public (submit-referral (job-id uint) (candidate-name (string-utf8 100)) (candidate-contact (string-utf8 100)))
  (let (
    (job (unwrap! (map-get? job-postings job-id) err-job-not-found))
    (new-referral-id (increment-referral-nonce))
    (lookup-key { job-id: job-id, candidate-contact: candidate-contact })
  )
    (asserts! (is-eq (get status job) status-active) err-invalid-status)
    (asserts! (is-valid-string candidate-name max-candidate-name-length) err-invalid-params)
    (asserts! (is-valid-string candidate-contact max-candidate-name-length) err-invalid-params)
    (asserts! (is-none (map-get? referral-lookup lookup-key)) err-duplicate-referral)
    
    (map-set referrals new-referral-id {
      job-id: job-id,
      referrer: tx-sender,
      candidate-name: candidate-name,
      candidate-contact: candidate-contact,
      submitted-at: burn-block-height,
      status: referral-pending,
      verified-at: none,
      reward-claimed: false,
      reward-amount: (get reward-amount job)
    })
    
    (map-set referral-lookup lookup-key new-referral-id)
    
    (map-set job-postings job-id (merge job {
      total-referrals: (+ (get total-referrals job) u1)
    }))
    
    (var-set total-referrals-submitted (+ (var-get total-referrals-submitted) u1))
    (update-user-stats tx-sender u1 u0 u0 1)
    
    (ok new-referral-id)
  )
)

(define-public (verify-hire (referral-id uint))
  (let (
    (referral (unwrap! (map-get? referrals referral-id) err-referral-not-found))
    (job (unwrap! (map-get? job-postings (get job-id referral)) err-job-not-found))
    (reward-amount (get reward-amount referral))
    (platform-fee (calculate-platform-fee reward-amount))
    (referrer-reward (calculate-referrer-reward reward-amount))
  )
    (asserts! (is-eq tx-sender (get employer job)) err-unauthorized)
    (asserts! (is-eq (get status referral) referral-pending) err-already-verified)
    
    (map-set referrals referral-id (merge referral {
      status: referral-verified,
      verified-at: (some burn-block-height),
      reward-claimed: true
    }))
    
    (map-set job-postings (get job-id referral) (merge job {
      successful-hires: (+ (get successful-hires job) u1)
    }))
    
    (var-set total-hires-verified (+ (var-get total-hires-verified) u1))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
    (var-set platform-fees-accumulated (+ (var-get platform-fees-accumulated) platform-fee))
    
    (update-user-stats (get referrer referral) u0 u1 referrer-reward -1)
    (update-employer-stats (get employer job) u0 u1 reward-amount 0)
    
    (ok {
      referral-id: referral-id,
      referrer: (get referrer referral),
      reward-amount: referrer-reward,
      platform-fee: platform-fee
    })
  )
)

(define-public (reject-referral (referral-id uint))
  (let (
    (referral (unwrap! (map-get? referrals referral-id) err-referral-not-found))
    (job (unwrap! (map-get? job-postings (get job-id referral)) err-job-not-found))
  )
    (asserts! (is-eq tx-sender (get employer job)) err-unauthorized)
    (asserts! (is-eq (get status referral) referral-pending) err-already-verified)
    
    (map-set referrals referral-id (merge referral {
      status: referral-rejected
    }))
    
    (update-user-stats (get referrer referral) u0 u0 u0 -1)
    
    (ok true)
  )
)

(define-public (update-job-status (job-id uint) (new-status uint))
  (let (
    (job (unwrap! (map-get? job-postings job-id) err-job-not-found))
  )
    (asserts! (is-eq tx-sender (get employer job)) err-unauthorized)
    (asserts! (or (is-eq new-status status-active) (or (is-eq new-status status-paused) (is-eq new-status status-closed))) err-invalid-params)
    
    (map-set job-postings job-id (merge job {
      status: new-status
    }))
    
    (if (is-eq new-status status-closed)
      (begin
        (update-employer-stats tx-sender u0 u0 u0 -1)
        true
      )
      true
    )
    
    (ok true)
  )
)

(define-public (withdraw-platform-fees (amount uint))
  (let (
    (current-fees (var-get platform-fees-accumulated))
  )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= amount current-fees) err-insufficient-reward)
    
    (var-set platform-fees-accumulated (- current-fees amount))
    
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= new-fee u20) err-invalid-params)
    
    (var-set current-platform-fee new-fee)
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-job-posting (job-id uint))
  (ok (map-get? job-postings job-id))
)

(define-read-only (get-referral (referral-id uint))
  (ok (map-get? referrals referral-id))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-referral-stats user))
)

(define-read-only (get-employer-stats (employer principal))
  (ok (map-get? employer-stats employer))
)

(define-read-only (get-platform-stats)
  (ok {
    total-jobs: (var-get total-jobs-created),
    total-referrals: (var-get total-referrals-submitted),
    total-hires: (var-get total-hires-verified),
    total-rewards: (var-get total-rewards-distributed),
    platform-fees: (var-get platform-fees-accumulated),
    current-fee: (var-get current-platform-fee)
  })
)

(define-read-only (calculate-reward-split (reward-amount uint))
  (ok {
    platform-fee: (calculate-platform-fee reward-amount),
    referrer-reward: (calculate-referrer-reward reward-amount),
    total: reward-amount
  })
)

(define-read-only (check-duplicate-referral (job-id uint) (candidate-contact (string-utf8 100)))
  (ok (map-get? referral-lookup { job-id: job-id, candidate-contact: candidate-contact }))
)

(define-read-only (get-job-referral-count (job-id uint))
  (let (
    (job (map-get? job-postings job-id))
  )
    (ok (get total-referrals (default-to { employer: contract-owner, title: u"", description: u"", reward-amount: u0, status: u0, created-at: u0, total-referrals: u0, successful-hires: u0, reward-pool: u0 } job)))
  )
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

(define-read-only (is-job-active (job-id uint))
  (let (
    (job (map-get? job-postings job-id))
  )
    (ok (and 
      (is-some job)
      (is-eq (get status (unwrap! job (err u0))) status-active)
    ))
  )
)

(define-read-only (get-referral-by-candidate (job-id uint) (candidate-contact (string-utf8 100)))
  (let (
    (referral-id (map-get? referral-lookup { job-id: job-id, candidate-contact: candidate-contact }))
  )
    (ok (if (is-some referral-id)
      (map-get? referrals (unwrap-panic referral-id))
      none
    ))
  )
)

;; title: job-referral-rewards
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

