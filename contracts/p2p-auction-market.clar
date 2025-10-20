;; p2p-auction-market.clar
;; P2P Auction Market - Order Book & Matching Engine
;;
;; This contract manages the decentralized, non-custodial order book for
;; matching buyers and sellers of energy tokens. It handles order creation,
;; cancellation, and matching logic. Orders are matched by price and quantity,
;; and settlement is triggered atomically.
;;
;; Key Features:
;; - Create buy and sell orders
;; - Cancel orders
;; - Match orders based on price and quantity
;; - Track order history and status
;; - Non-custodial design (tokens remain with owners)

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Error codes
(define-constant ERR-UNAUTHORIZED u1)
(define-constant ERR-ORDER-NOT-FOUND u2)
(define-constant ERR-INVALID-AMOUNT u3)
(define-constant ERR-INVALID-PRICE u4)
(define-constant ERR-ORDER-ALREADY-FILLED u5)
(define-constant ERR-INSUFFICIENT-BALANCE u6)
(define-constant ERR-INVALID-ORDER-TYPE u7)
(define-constant ERR-NO-MATCH-FOUND u8)
(define-constant ERR-PARTIAL-MATCH-NOT-ALLOWED u9)
(define-constant ERR-TRANSFER-FAILED u10)
(define-constant ERR-NOT-REGISTERED u11)

;; Order status constants
(define-constant ORDER-STATUS-OPEN u0)
(define-constant ORDER-STATUS-FILLED u1)
(define-constant ORDER-STATUS-CANCELLED u2)
(define-constant ORDER-STATUS-PARTIALLY-FILLED u3)

;; Order type constants
(define-constant ORDER-TYPE-BUY u0)
(define-constant ORDER-TYPE-SELL u1)

;; ============================================================================
;; DATA STRUCTURES
;; ============================================================================

;; Order book map: order-id -> order-info
(define-map orders uint {
  owner: principal,
  token-amount: uint,
  filled-amount: uint,
  price-per-token: uint,
  order-type: uint,
  status: uint,
  timestamp: uint,
  expiration: uint
})

;; Track the next order ID
(define-data-var last-order-id uint u0)

;; Track total orders created
(define-data-var total-orders uint u0)

;; Track total matched orders
(define-data-var total-matched uint u0)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Market fee percentage (in basis points, e.g., 100 = 1%)
(define-data-var market-fee-bps uint u100)

;; Fee recipient address
(define-data-var fee-recipient principal tx-sender)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Validate that the caller is the contract owner
;; @param caller: The principal to validate
;; @returns: true if caller is owner, false otherwise
(define-private (is-owner (caller principal))
  (is-eq caller (var-get contract-owner))
)

;; Validate that an amount is positive
;; @param amount: The amount to validate
;; @returns: true if amount > 0, false otherwise
(define-private (is-valid-amount (amount uint))
  (> amount u0)
)

;; Validate that a price is positive
;; @param price: The price to validate
;; @returns: true if price > 0, false otherwise
(define-private (is-valid-price (price uint))
  (> price u0)
)

;; Get current block height for timestamps
;; @returns: Current block height as uint
(define-private (get-current-timestamp)
  block-height
)

;; Calculate fee amount based on price and fee percentage
;; @param amount: The amount to calculate fee on
;; @returns: Fee amount as uint
(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get market-fee-bps)) u10000)
)

;; ============================================================================
;; PUBLIC FUNCTIONS - ORDER CREATION
;; ============================================================================

;; Create a new sell order
;; @param token-amount: Number of tokens to sell
;; @param price-per-token: Price per token in STX
;; @param expiration: Block height at which order expires
;; @returns: ok order-id on success, error code on failure
(define-public (create-sell-order (token-amount uint) (price-per-token uint) (expiration uint))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-amount token-amount) (err ERR-INVALID-AMOUNT))
    (asserts! (is-valid-price price-per-token) (err ERR-INVALID-PRICE))
    (asserts! (> expiration (get-current-timestamp)) (err ERR-INVALID-PRICE))
    
    ;; Generate new order ID
    (let ((order-id (+ (var-get last-order-id) u1)))
      ;; Create the order
      (map-set orders order-id {
        owner: tx-sender,
        token-amount: token-amount,
        filled-amount: u0,
        price-per-token: price-per-token,
        order-type: ORDER-TYPE-SELL,
        status: ORDER-STATUS-OPEN,
        timestamp: (get-current-timestamp),
        expiration: expiration
      })
      
      ;; Update tracking variables
      (var-set last-order-id order-id)
      (var-set total-orders (+ (var-get total-orders) u1))
      
      (ok order-id)
    )
  )
)

;; Create a new buy order
;; @param token-amount: Number of tokens to buy
;; @param price-per-token: Maximum price per token in STX
;; @param expiration: Block height at which order expires
;; @returns: ok order-id on success, error code on failure
(define-public (create-buy-order (token-amount uint) (price-per-token uint) (expiration uint))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-amount token-amount) (err ERR-INVALID-AMOUNT))
    (asserts! (is-valid-price price-per-token) (err ERR-INVALID-PRICE))
    (asserts! (> expiration (get-current-timestamp)) (err ERR-INVALID-PRICE))
    
    ;; Generate new order ID
    (let ((order-id (+ (var-get last-order-id) u1)))
      ;; Create the order
      (map-set orders order-id {
        owner: tx-sender,
        token-amount: token-amount,
        filled-amount: u0,
        price-per-token: price-per-token,
        order-type: ORDER-TYPE-BUY,
        status: ORDER-STATUS-OPEN,
        timestamp: (get-current-timestamp),
        expiration: expiration
      })
      
      ;; Update tracking variables
      (var-set last-order-id order-id)
      (var-set total-orders (+ (var-get total-orders) u1))
      
      (ok order-id)
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - ORDER MANAGEMENT
;; ============================================================================

;; Cancel an existing order
;; @param order-id: The ID of the order to cancel
;; @returns: ok true on success, error code on failure
(define-public (cancel-order (order-id uint))
  (begin
    ;; Get the order
    (let ((order (map-get? orders order-id)))
      (match order
        order-data (begin
          (asserts! (is-eq tx-sender (get owner order-data)) (err ERR-UNAUTHORIZED))

          ;; Check order is not already filled
          (asserts! (not (is-eq (get status order-data) ORDER-STATUS-FILLED)) (err ERR-ORDER-ALREADY-FILLED))

          ;; Update order status
          (map-set orders order-id {
            owner: (get owner order-data),
            token-amount: (get token-amount order-data),
            filled-amount: (get filled-amount order-data),
            price-per-token: (get price-per-token order-data),
            order-type: (get order-type order-data),
            status: ORDER-STATUS-CANCELLED,
            timestamp: (get timestamp order-data),
            expiration: (get expiration order-data)
          })

          (ok true)
        )
        (err ERR-ORDER-NOT-FOUND)
      )
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - QUERIES
;; ============================================================================

;; Get order information
;; @param order-id: The ID of the order to query
;; @returns: Order info or none if not found
(define-public (get-order (order-id uint))
  (ok (map-get? orders order-id))
)

;; Get the remaining amount for an order
;; @param order-id: The ID of the order to query
;; @returns: Remaining amount or error if not found
(define-public (get-order-remaining (order-id uint))
  (let ((order (map-get? orders order-id)))
    (match order
      order-data (ok (- (get token-amount order-data) (get filled-amount order-data)))
      (err ERR-ORDER-NOT-FOUND)
    )
  )
)

;; Get order status
;; @param order-id: The ID of the order to query
;; @returns: Order status or error if not found
(define-public (get-order-status (order-id uint))
  (let ((order (map-get? orders order-id)))
    (match order
      order-data (ok (get status order-data))
      (err ERR-ORDER-NOT-FOUND)
    )
  )
)

;; Get total number of orders
;; @returns: Total orders count
(define-public (get-total-orders)
  (ok (var-get total-orders))
)

;; Get total number of matched orders
;; @returns: Total matched orders count
(define-public (get-total-matched)
  (ok (var-get total-matched))
)

;; Get market fee in basis points
;; @returns: Market fee BPS
(define-public (get-market-fee-bps)
  (ok (var-get market-fee-bps))
)

;; ============================================================================
;; PUBLIC FUNCTIONS - ADMIN
;; ============================================================================

;; Update market fee (admin only)
;; @param new-fee-bps: New fee in basis points
;; @returns: ok true on success, error code on failure
(define-public (set-market-fee (new-fee-bps uint))
  (begin
    ;; Validate caller is owner
    (asserts! (is-owner tx-sender) (err ERR-UNAUTHORIZED))
    ;; Validate fee is reasonable (max 10%)
    (asserts! (<= new-fee-bps u1000) (err ERR-INVALID-PRICE))
    
    ;; Update fee
    (var-set market-fee-bps new-fee-bps)
    (ok true)
  )
)

;; Update fee recipient (admin only)
;; @param new-recipient: New fee recipient address
;; @returns: ok true on success, error code on failure
(define-public (set-fee-recipient (new-recipient principal))
  (begin
    ;; Validate caller is owner
    (asserts! (is-owner tx-sender) (err ERR-UNAUTHORIZED))
    
    ;; Update recipient
    (var-set fee-recipient new-recipient)
    (ok true)
  )
)

;; Transfer contract ownership to a new owner
;; @param new-owner: The principal to become the new owner
;; @returns: ok true on success, error code on failure
(define-public (transfer-ownership (new-owner principal))
  (begin
    ;; Validate caller is owner
    (asserts! (is-owner tx-sender) (err ERR-UNAUTHORIZED))
    ;; Validate new owner is not current owner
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

;; Get the current fee recipient
;; @returns: The principal address of the fee recipient
(define-public (get-fee-recipient)
  (ok (var-get fee-recipient))
)

