
;; title: SafeGuard
;; version: 1.0.0
;; summary: DeFi lending smart contract with comprehensive insurance backing
;; description: SafeGuard provides secure lending operations with insurance coverage for all participants

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1000))
(define-constant ERR_INSUFFICIENT_FUNDS (err u1001))
(define-constant ERR_LOAN_NOT_FOUND (err u1002))
(define-constant ERR_LOAN_ALREADY_EXISTS (err u1003))
(define-constant ERR_INVALID_AMOUNT (err u1004))
(define-constant ERR_LOAN_NOT_ACTIVE (err u1005))
(define-constant ERR_COLLATERAL_INSUFFICIENT (err u1006))
(define-constant ERR_INSURANCE_INSUFFICIENT (err u1007))
(define-constant ERR_LIQUIDATION_NOT_ALLOWED (err u1008))

;; Lending parameters
(define-constant MIN_LOAN_AMOUNT u100000000) ;; 100 STX minimum
(define-constant MAX_LOAN_AMOUNT u10000000000000) ;; 100,000 STX maximum
(define-constant COLLATERAL_RATIO u150) ;; 150% collateralization requirement
(define-constant INTEREST_RATE u500) ;; 5% annual interest rate (in basis points)
(define-constant INSURANCE_RATE u200) ;; 2% insurance premium rate
(define-constant LIQUIDATION_THRESHOLD u120) ;; 120% liquidation threshold

;; data vars
(define-data-var contract-paused bool false)
(define-data-var total-loans-issued uint u0)
(define-data-var total-insurance-pool uint u0)
(define-data-var next-loan-id uint u1)

;; data maps
(define-map loans
  uint ;; loan-id
  {
    borrower: principal,
    amount: uint,
    collateral: uint,
    interest-rate: uint,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 10) ;; "active", "repaid", "liquidated"
  }
)

(define-map user-loans
  principal ;; borrower
  (list 10 uint) ;; list of loan IDs (max 10 loans per user)
)

(define-map insurance-providers
  principal ;; provider
  {
    amount: uint,
    coverage-start: uint,
    rewards-earned: uint
  }
)

(define-map collateral-balances
  principal ;; user
  uint ;; collateral amount
)

;; public functions

;; Initialize insurance pool with funds
(define-public (provide-insurance (amount uint))
  (let
    (
      (current-provider (default-to {amount: u0, coverage-start: u0, rewards-earned: u0} 
                                   (map-get? insurance-providers tx-sender)))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update insurance provider record
    (map-set insurance-providers tx-sender
      {
        amount: (+ (get amount current-provider) amount),
        coverage-start: block-height,
        rewards-earned: (get rewards-earned current-provider)
      })
    
    ;; Update total insurance pool
    (var-set total-insurance-pool (+ (var-get total-insurance-pool) amount))
    
    (ok amount)
  )
)

;; Deposit collateral for future loans
(define-public (deposit-collateral (amount uint))
  (let
    (
      (current-collateral (default-to u0 (map-get? collateral-balances tx-sender)))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    
    ;; Transfer STX collateral to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update collateral balance
    (map-set collateral-balances tx-sender (+ current-collateral amount))
    
    (ok amount)
  )
)

;; Request a loan with collateral backing
(define-public (request-loan (loan-amount uint) (loan-duration-blocks uint))
  (let
    (
      (loan-id (var-get next-loan-id))
      (required-collateral (* loan-amount COLLATERAL_RATIO))
      (user-collateral (default-to u0 (map-get? collateral-balances tx-sender)))
      (insurance-premium (/ (* loan-amount INSURANCE_RATE) u10000))
      (current-user-loans (default-to (list) (map-get? user-loans tx-sender)))
    )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (and (>= loan-amount MIN_LOAN_AMOUNT) (<= loan-amount MAX_LOAN_AMOUNT)) ERR_INVALID_AMOUNT)
    (asserts! (>= (/ (* user-collateral u100) required-collateral) u100) ERR_COLLATERAL_INSUFFICIENT)
    (asserts! (>= (var-get total-insurance-pool) insurance-premium) ERR_INSURANCE_INSUFFICIENT)
    (asserts! (< (len current-user-loans) u10) ERR_LOAN_ALREADY_EXISTS)
    
    ;; Create loan record
    (map-set loans loan-id
      {
        borrower: tx-sender,
        amount: loan-amount,
        collateral: (/ required-collateral u100),
        interest-rate: INTEREST_RATE,
        start-block: block-height,
        end-block: (+ block-height loan-duration-blocks),
        status: "active"
      })
    
    ;; Update user's loan list
    (map-set user-loans tx-sender (unwrap! (as-max-len? (append current-user-loans loan-id) u10) ERR_LOAN_ALREADY_EXISTS))
    
    ;; Update collateral balance (lock the collateral)
    (map-set collateral-balances tx-sender (- user-collateral (/ required-collateral u100)))
    
    ;; Transfer loan amount to borrower
    (try! (as-contract (stx-transfer? loan-amount tx-sender tx-sender)))
    
    ;; Update contract state
    (var-set next-loan-id (+ loan-id u1))
    (var-set total-loans-issued (+ (var-get total-loans-issued) u1))
    
    (ok loan-id)
  )
)

;; Repay a loan with interest
(define-public (repay-loan (loan-id uint))
  (let
    (
      (loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND))
      (principal-amount (get amount loan))
      (blocks-elapsed (- block-height (get start-block loan)))
      (interest-amount (/ (* (* principal-amount (get interest-rate loan)) blocks-elapsed) (* u10000 u144 u365))) ;; Rough annual calculation
      (total-repayment (+ principal-amount interest-amount))
      (collateral-amount (get collateral loan))
    )
    (asserts! (is-eq (get borrower loan) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status loan) "active") ERR_LOAN_NOT_ACTIVE)
    
    ;; Transfer repayment to contract
    (try! (stx-transfer? total-repayment tx-sender (as-contract tx-sender)))
    
    ;; Update loan status
    (map-set loans loan-id (merge loan {status: "repaid"}))
    
    ;; Return collateral to borrower
    (try! (as-contract (stx-transfer? collateral-amount tx-sender tx-sender)))
    
    ;; Update borrower's collateral balance
    (let
      (
        (current-collateral (default-to u0 (map-get? collateral-balances tx-sender)))
      )
      (map-set collateral-balances tx-sender (+ current-collateral collateral-amount))
    )
    
    (ok total-repayment)
  )
)

;; Liquidate an undercollateralized loan
(define-public (liquidate-loan (loan-id uint))
  (let
    (
      (loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND))
      (collateral-value (get collateral loan))
      (loan-amount (get amount loan))
      (current-ratio (/ (* collateral-value u100) loan-amount))
    )
    (asserts! (is-eq (get status loan) "active") ERR_LOAN_NOT_ACTIVE)
    (asserts! (< current-ratio LIQUIDATION_THRESHOLD) ERR_LIQUIDATION_NOT_ALLOWED)
    
    ;; Update loan status to liquidated
    (map-set loans loan-id (merge loan {status: "liquidated"}))
    
    ;; Transfer collateral to liquidator (caller)
    (try! (as-contract (stx-transfer? collateral-value tx-sender tx-sender)))
    
    ;; Use insurance pool to cover the shortfall
    (let
      (
        (shortfall (if (> loan-amount collateral-value) (- loan-amount collateral-value) u0))
      )
      (if (> shortfall u0)
        (var-set total-insurance-pool (- (var-get total-insurance-pool) shortfall))
        true
      )
    )
    
    (ok collateral-value)
  )
)

;; Withdraw insurance rewards
(define-public (withdraw-insurance-rewards)
  (let
    (
      (provider-info (unwrap! (map-get? insurance-providers tx-sender) ERR_UNAUTHORIZED))
      (rewards (get rewards-earned provider-info))
    )
    (asserts! (> rewards u0) ERR_INSUFFICIENT_FUNDS)
    
    ;; Transfer rewards to provider
    (try! (as-contract (stx-transfer? rewards tx-sender tx-sender)))
    
    ;; Reset rewards balance
    (map-set insurance-providers tx-sender (merge provider-info {rewards-earned: u0}))
    
    (ok rewards)
  )
)

;; Emergency pause (contract owner only)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Emergency unpause (contract owner only)
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; read only functions

;; Get loan details
(define-read-only (get-loan (loan-id uint))
  (map-get? loans loan-id)
)

;; Get user's loans
(define-read-only (get-user-loans (user principal))
  (map-get? user-loans user)
)

;; Get user's collateral balance
(define-read-only (get-collateral-balance (user principal))
  (default-to u0 (map-get? collateral-balances user))
)

;; Get insurance provider info
(define-read-only (get-insurance-provider (provider principal))
  (map-get? insurance-providers provider)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-loans: (var-get total-loans-issued),
    total-insurance: (var-get total-insurance-pool),
    contract-paused: (var-get contract-paused),
    next-loan-id: (var-get next-loan-id)
  }
)

;; Calculate loan health ratio
(define-read-only (get-loan-health (loan-id uint))
  (match (map-get? loans loan-id)
    loan-data (let
      (
        (collateral-value (get collateral loan-data))
        (loan-amount (get amount loan-data))
      )
      (if (> loan-amount u0)
        (some (/ (* collateral-value u100) loan-amount))
        none
      )
    )
    none
  )
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; private functions

;; Calculate interest for a given time period
(define-private (calculate-interest (principal uint) (rate uint) (blocks uint))
  (/ (* (* principal rate) blocks) (* u10000 u144 u365))
)

;; Validate loan parameters
(define-private (validate-loan-params (amount uint) (collateral uint))
  (and 
    (>= amount MIN_LOAN_AMOUNT)
    (<= amount MAX_LOAN_AMOUNT)
    (>= collateral (* amount COLLATERAL_RATIO))
  )
)
