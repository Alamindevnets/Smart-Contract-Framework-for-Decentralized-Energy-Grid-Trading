;; ft-energy-token.clar
;; Fungible Token Contract for Energy Trading (SIP-010 Compliant)
;;
;; This contract implements a SIP-010 compliant fungible token representing
;; tradable energy capacity/value on the decentralized energy grid.
;; The token (NRG) serves as the primary medium of exchange within the marketplace.
;;
;; Key Features:
;; - Minting and burning of energy tokens
;; - Transfer functionality with balance tracking
;; - Approval mechanism for delegated transfers
;; - Comprehensive error handling and validation

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Token metadata constants
(define-constant TOKEN-NAME "Energy Token")
(define-constant TOKEN-SYMBOL "NRG")
(define-constant TOKEN-DECIMALS u8)
(define-constant TOKEN-URI "https://energy-grid.stacks/nrg")

;; Error codes
(define-constant ERR-UNAUTHORIZED u1)
(define-constant ERR-INSUFFICIENT-BALANCE u2)
(define-constant ERR-INSUFFICIENT-ALLOWANCE u3)
(define-constant ERR-INVALID-AMOUNT u4)
(define-constant ERR-TRANSFER-FAILED u5)
(define-constant ERR-BURN-FAILED u6)
(define-constant ERR-MINT-FAILED u7)

;; ============================================================================
;; DATA STRUCTURES
;; ============================================================================

;; Define the fungible token
(define-fungible-token energy-token)

;; Track total supply of tokens
(define-data-var total-supply uint u0)

;; Track the contract owner/deployer
(define-data-var contract-owner principal tx-sender)

;; Map to track allowances: (spender, owner) -> amount
(define-map allowances
  { spender: principal, owner: principal }
  { amount: uint }
)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Validate that the caller is the contract owner
;; @param caller: The principal to validate
;; @returns: true if caller is owner, error otherwise
(define-private (is-owner (caller principal))
  (is-eq caller (var-get contract-owner))
)

;; Validate that an amount is positive
;; @param amount: The amount to validate
;; @returns: true if amount > 0, error otherwise
(define-private (is-valid-amount (amount uint))
  (> amount u0)
)

;; ============================================================================
;; PUBLIC FUNCTIONS - TOKEN METADATA (SIP-010)
;; ============================================================================

;; Get the name of the token
;; @returns: Token name as string-ascii
(define-public (get-name)
  (ok TOKEN-NAME)
)

;; Get the symbol of the token
;; @returns: Token symbol as string-ascii
(define-public (get-symbol)
  (ok TOKEN-SYMBOL)
)

;; Get the number of decimals for the token
;; @returns: Number of decimals (u8)
(define-public (get-decimals)
  (ok TOKEN-DECIMALS)
)

;; Get the URI for token metadata
;; @returns: Token URI as string-ascii
(define-public (get-token-uri)
  (ok (some TOKEN-URI))
)

;; Get the total supply of tokens in circulation
;; @returns: Total supply as uint
(define-public (get-total-supply)
  (ok (var-get total-supply))
)

;; Get the balance of a specific principal
;; @param owner: The principal whose balance to check
;; @returns: Balance as uint
(define-public (get-balance (owner principal))
  (ok (ft-get-balance energy-token owner))
)

;; ============================================================================
;; PUBLIC FUNCTIONS - TRANSFERS (SIP-010)
;; ============================================================================

;; Transfer tokens from sender to recipient
;; @param amount: Number of tokens to transfer
;; @param sender: The principal sending tokens
;; @param recipient: The principal receiving tokens
;; @returns: ok true on success, error code on failure
(define-public (transfer (amount uint) (sender principal) (recipient principal))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-amount amount) (err ERR-INVALID-AMOUNT))
    (asserts! (is-eq tx-sender sender) (err ERR-UNAUTHORIZED))
    (asserts! (not (is-eq sender recipient)) (err ERR-TRANSFER-FAILED))
    
    ;; Perform the transfer
    (match (ft-transfer? energy-token amount sender recipient)
      success (ok true)
      error (err ERR-TRANSFER-FAILED)
    )
  )
)

;; Transfer tokens on behalf of another principal (requires approval)
;; @param amount: Number of tokens to transfer
;; @param sender: The principal whose tokens are being transferred
;; @param recipient: The principal receiving tokens
;; @returns: ok true on success, error code on failure
(define-public (transfer-from (amount uint) (sender principal) (recipient principal))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-amount amount) (err ERR-INVALID-AMOUNT))
    (asserts! (not (is-eq sender recipient)) (err ERR-TRANSFER-FAILED))
    
    ;; Check allowance
    (let ((current-allowance (default-to u0 (get amount (map-get? allowances { spender: tx-sender, owner: sender })))))
      (asserts! (>= current-allowance amount) (err ERR-INSUFFICIENT-ALLOWANCE))
      
      ;; Perform the transfer
      (match (ft-transfer? energy-token amount sender recipient)
        success (begin
          ;; Update allowance
          (map-set allowances
            { spender: tx-sender, owner: sender }
            { amount: (- current-allowance amount) }
          )
          (ok true)
        )
        error (err ERR-TRANSFER-FAILED)
      )
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - APPROVALS (SIP-010)
;; ============================================================================

;; Approve a spender to transfer tokens on behalf of the owner
;; @param spender: The principal being approved to spend tokens
;; @param amount: The maximum amount the spender can transfer
;; @returns: ok true on success, error code on failure
(define-public (approve (spender principal) (amount uint))
  (begin
    ;; Validate inputs
    (asserts! (not (is-eq tx-sender spender)) (err ERR-UNAUTHORIZED))
    
    ;; Set the allowance
    (map-set allowances
      { spender: spender, owner: tx-sender }
      { amount: amount }
    )
    (ok true)
  )
)

;; Get the allowance for a spender to transfer tokens on behalf of an owner
;; @param spender: The principal with spending approval
;; @param owner: The principal who granted the approval
;; @returns: Allowance amount as uint
(define-public (get-allowance (spender principal) (owner principal))
  (ok (default-to u0 (get amount (map-get? allowances { spender: spender, owner: owner }))))
)

;; ============================================================================
;; PUBLIC FUNCTIONS - MINTING (ADMIN ONLY)
;; ============================================================================

;; Mint new tokens and assign them to a recipient
;; Only the contract owner can mint tokens
;; @param amount: Number of tokens to mint
;; @param recipient: The principal receiving the minted tokens
;; @returns: ok true on success, error code on failure
(define-public (mint (amount uint) (recipient principal))
  (begin
    ;; Validate caller is owner
    (asserts! (is-owner tx-sender) (err ERR-UNAUTHORIZED))
    ;; Validate amount
    (asserts! (is-valid-amount amount) (err ERR-INVALID-AMOUNT))
    
    ;; Mint the tokens
    (match (ft-mint? energy-token amount recipient)
      success (begin
        ;; Update total supply
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)
      )
      error (err ERR-MINT-FAILED)
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - BURNING
;; ============================================================================

;; Burn tokens from the caller's balance
;; @param amount: Number of tokens to burn
;; @returns: ok true on success, error code on failure
(define-public (burn (amount uint))
  (begin
    ;; Validate amount
    (asserts! (is-valid-amount amount) (err ERR-INVALID-AMOUNT))
    
    ;; Burn the tokens
    (match (ft-burn? energy-token amount tx-sender)
      success (begin
        ;; Update total supply
        (var-set total-supply (- (var-get total-supply) amount))
        (ok true)
      )
      error (err ERR-BURN-FAILED)
    )
  )
)

;; Burn tokens from a specific principal (requires approval or ownership)
;; @param amount: Number of tokens to burn
;; @param owner: The principal whose tokens are being burned
;; @returns: ok true on success, error code on failure
(define-public (burn-from (amount uint) (owner principal))
  (begin
    ;; Validate amount
    (asserts! (is-valid-amount amount) (err ERR-INVALID-AMOUNT))
    
    ;; Check if caller is owner or has allowance
    (if (is-eq tx-sender owner)
      ;; Owner can burn their own tokens
      (match (ft-burn? energy-token amount owner)
        success (begin
          (var-set total-supply (- (var-get total-supply) amount))
          (ok true)
        )
        error (err ERR-BURN-FAILED)
      )
      ;; Non-owner must have allowance
      (let ((current-allowance (default-to u0 (get amount (map-get? allowances { spender: tx-sender, owner: owner })))))
        (asserts! (>= current-allowance amount) (err ERR-INSUFFICIENT-ALLOWANCE))
        
        (match (ft-burn? energy-token amount owner)
          success (begin
            ;; Update allowance
            (map-set allowances
              { spender: tx-sender, owner: owner }
              { amount: (- current-allowance amount) }
            )
            ;; Update total supply
            (var-set total-supply (- (var-get total-supply) amount))
            (ok true)
          )
          error (err ERR-BURN-FAILED)
        )
      )
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - ADMIN
;; ============================================================================

;; Transfer contract ownership to a new owner
;; Only the current owner can transfer ownership
;; @param new-owner: The principal to become the new owner
;; @returns: ok true on success, error code on failure
(define-public (transfer-ownership (new-owner principal))
  (begin
    ;; Validate caller is owner
    (asserts! (is-owner tx-sender) (err ERR-UNAUTHORIZED))
    ;; Validate new owner is not zero address
    (asserts! (not (is-eq new-owner tx-sender)) (err ERR-UNAUTHORIZED))
    
    ;; Transfer ownership
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Get the current contract owner
;; @returns: The principal address of the contract owner
(define-public (get-owner)
  (ok (var-get contract-owner))
)

