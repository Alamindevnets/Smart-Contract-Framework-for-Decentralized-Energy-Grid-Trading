;; prosumer-registry.clar
;; Prosumer Identity and Meter Data Registry Contract
;;
;; This contract manages the registration and authorization of prosumers
;; (consumers who also produce renewable energy) and links them to their
;; unique smart meter identifiers. It also stores Gaia URIs for off-chain
;; meter data and signed energy reports.
;;
;; Key Features:
;; - Prosumer registration with meter ID and Gaia URI
;; - Meter ID to owner mapping for reverse lookups
;; - Activation/deactivation of prosumer accounts
;; - Meter data hash anchoring for data provenance
;; - Admin controls for registry management

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Error codes
(define-constant ERR-UNAUTHORIZED u1)
(define-constant ERR-ALREADY-REGISTERED u2)
(define-constant ERR-NOT-REGISTERED u3)
(define-constant ERR-INVALID-METER-ID u4)
(define-constant ERR-INVALID-GAIA-URI u5)
(define-constant ERR-METER-ID-TAKEN u6)
(define-constant ERR-INACTIVE-PROSUMER u7)

;; Meter ID and URI length constraints
(define-constant MAX-METER-ID-LENGTH u64)
(define-constant MAX-GAIA-URI-LENGTH u256)

;; ============================================================================
;; DATA STRUCTURES
;; ============================================================================

;; Prosumer information map: principal -> prosumer-info
(define-map prosumer-info principal {
  meter-id: (string-ascii 64),
  gaia-uri: (string-ascii 256),
  is-active: bool,
  registration-timestamp: uint,
  last-update-timestamp: uint
})

;; Reverse lookup: meter-id -> owner principal
(define-map meter-to-owner (string-ascii 64) principal)

;; Meter data hash registry: (owner, meter-id) -> hash
;; Stores cryptographic hashes of meter readings for data provenance
(define-map meter-data-hashes
  { owner: principal, meter-id: (string-ascii 64) }
  { data-hash: (buff 32), timestamp: uint }
)

;; Track the contract owner/deployer
(define-data-var contract-owner principal tx-sender)

;; Track total number of registered prosumers
(define-data-var total-prosumers uint u0)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Validate that the caller is the contract owner
;; @param caller: The principal to validate
;; @returns: true if caller is owner, error otherwise
(define-private (is-owner (caller principal))
  (is-eq caller (var-get contract-owner))
)

;; Validate meter ID format (non-empty, within length limits)
;; @param meter-id: The meter ID to validate
;; @returns: true if valid, false otherwise
(define-private (is-valid-meter-id (meter-id (string-ascii 64)))
  (and
    (> (len meter-id) u0)
    (<= (len meter-id) MAX-METER-ID-LENGTH)
  )
)

;; Validate Gaia URI format (non-empty, within length limits)
;; @param gaia-uri: The Gaia URI to validate
;; @returns: true if valid, false otherwise
(define-private (is-valid-gaia-uri (gaia-uri (string-ascii 256)))
  (and
    (> (len gaia-uri) u0)
    (<= (len gaia-uri) MAX-GAIA-URI-LENGTH)
  )
)

;; Get current block height for timestamps
;; @returns: Current block height as uint
(define-private (get-current-timestamp)
  block-height
)

;; ============================================================================
;; PUBLIC FUNCTIONS - REGISTRATION
;; ============================================================================

;; Register a new prosumer with meter ID and Gaia URI
;; @param meter-id: Unique identifier for the smart meter
;; @param gaia-uri: URI pointing to off-chain meter data storage
;; @returns: ok true on success, error code on failure
(define-public (register-meter (meter-id (string-ascii 64)) (gaia-uri (string-ascii 256)))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-meter-id meter-id) (err ERR-INVALID-METER-ID))
    (asserts! (is-valid-gaia-uri gaia-uri) (err ERR-INVALID-GAIA-URI))
    
    ;; Check if already registered
    (asserts! (is-none (map-get? prosumer-info tx-sender)) (err ERR-ALREADY-REGISTERED))
    
    ;; Check if meter ID is already taken
    (asserts! (is-none (map-get? meter-to-owner meter-id)) (err ERR-METER-ID-TAKEN))
    
    ;; Register the prosumer
    (map-set prosumer-info tx-sender {
      meter-id: meter-id,
      gaia-uri: gaia-uri,
      is-active: true,
      registration-timestamp: (get-current-timestamp),
      last-update-timestamp: (get-current-timestamp)
    })
    
    ;; Create reverse mapping
    (map-set meter-to-owner meter-id tx-sender)
    
    ;; Increment total prosumers
    (var-set total-prosumers (+ (var-get total-prosumers) u1))
    
    (ok true)
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - UPDATES
;; ============================================================================

;; Update the Gaia URI for an existing prosumer
;; @param new-gaia-uri: New URI pointing to off-chain meter data storage
;; @returns: ok true on success, error code on failure
(define-public (update-gaia-uri (new-gaia-uri (string-ascii 256)))
  (begin
    ;; Validate input
    (asserts! (is-valid-gaia-uri new-gaia-uri) (err ERR-INVALID-GAIA-URI))

    ;; Check if prosumer is registered
    (let ((prosumer (map-get? prosumer-info tx-sender)))
      (match prosumer
        info (begin
          (map-set prosumer-info tx-sender {
            meter-id: (get meter-id info),
            gaia-uri: new-gaia-uri,
            is-active: (get is-active info),
            registration-timestamp: (get registration-timestamp info),
            last-update-timestamp: (get-current-timestamp)
          })
          (ok true)
        )
        (err ERR-NOT-REGISTERED)
      )
    )
  )
)

;; Anchor a meter data hash for data provenance
;; @param meter-id: The meter ID associated with the data
;; @param data-hash: Cryptographic hash of the meter reading
;; @returns: ok true on success, error code on failure
(define-public (anchor-meter-data-hash (meter-id (string-ascii 64)) (data-hash (buff 32)))
  (begin
    ;; Check if prosumer is registered
    (let ((prosumer (map-get? prosumer-info tx-sender)))
      (match prosumer
        info (begin
          (asserts! (is-eq meter-id (get meter-id info)) (err ERR-INVALID-METER-ID))
          (asserts! (get is-active info) (err ERR-INACTIVE-PROSUMER))

          ;; Store the data hash
          (map-set meter-data-hashes
            { owner: tx-sender, meter-id: meter-id }
            { data-hash: data-hash, timestamp: (get-current-timestamp) }
          )
          (ok true)
        )
        (err ERR-NOT-REGISTERED)
      )
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - ACTIVATION/DEACTIVATION
;; ============================================================================

;; Deactivate a prosumer account
;; @returns: ok true on success, error code on failure
(define-public (deactivate-account)
  (begin
    ;; Check if prosumer is registered
    (let ((prosumer (map-get? prosumer-info tx-sender)))
      (match prosumer
        info (begin
          (map-set prosumer-info tx-sender {
            meter-id: (get meter-id info),
            gaia-uri: (get gaia-uri info),
            is-active: false,
            registration-timestamp: (get registration-timestamp info),
            last-update-timestamp: (get-current-timestamp)
          })
          (ok true)
        )
        (err ERR-NOT-REGISTERED)
      )
    )
  )
)

;; Reactivate a prosumer account (admin only)
;; @param prosumer: The prosumer address to reactivate
;; @returns: ok true on success, error code on failure
(define-public (reactivate-account (prosumer principal))
  (begin
    ;; Validate caller is owner
    (asserts! (is-owner tx-sender) (err ERR-UNAUTHORIZED))

    ;; Check if prosumer is registered
    (let ((prosumer-data (map-get? prosumer-info prosumer)))
      (match prosumer-data
        info (begin
          (map-set prosumer-info prosumer {
            meter-id: (get meter-id info),
            gaia-uri: (get gaia-uri info),
            is-active: true,
            registration-timestamp: (get registration-timestamp info),
            last-update-timestamp: (get-current-timestamp)
          })
          (ok true)
        )
        (err ERR-NOT-REGISTERED)
      )
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - QUERIES
;; ============================================================================

;; Get prosumer information
;; @param prosumer: The prosumer address to query
;; @returns: Prosumer info or none if not registered
(define-public (get-prosumer-info (prosumer principal))
  (ok (map-get? prosumer-info prosumer))
)

;; Get meter ID for a prosumer
;; @param prosumer: The prosumer address to query
;; @returns: Meter ID or error if not registered
(define-public (get-meter-id (prosumer principal))
  (begin
    (let ((prosumer-data (map-get? prosumer-info prosumer)))
      (match prosumer-data
        info (ok (some (get meter-id info)))
        (ok none)
      )
    )
  )
)

;; Get Gaia URI for a prosumer
;; @param prosumer: The prosumer address to query
;; @returns: Gaia URI or error if not registered
(define-public (get-gaia-uri (prosumer principal))
  (begin
    (let ((prosumer-data (map-get? prosumer-info prosumer)))
      (match prosumer-data
        info (ok (some (get gaia-uri info)))
        (ok none)
      )
    )
  )
)

;; Check if a prosumer is active
;; @param prosumer: The prosumer address to query
;; @returns: true if active, false otherwise
(define-public (is-prosumer-active (prosumer principal))
  (begin
    (let ((prosumer-data (map-get? prosumer-info prosumer)))
      (match prosumer-data
        info (ok (get is-active info))
        (ok false)
      )
    )
  )
)

;; Get owner of a meter ID
;; @param meter-id: The meter ID to query
;; @returns: Owner principal or none if not found
(define-public (get-meter-owner (meter-id (string-ascii 64)))
  (ok (map-get? meter-to-owner meter-id))
)

;; Get meter data hash
;; @param prosumer: The prosumer address
;; @param meter-id: The meter ID
;; @returns: Data hash and timestamp or none if not found
(define-public (get-meter-data-hash (prosumer principal) (meter-id (string-ascii 64)))
  (ok (map-get? meter-data-hashes { owner: prosumer, meter-id: meter-id }))
)

;; Get total number of registered prosumers
;; @returns: Total prosumers count
(define-public (get-total-prosumers)
  (ok (var-get total-prosumers))
)

;; ============================================================================
;; PUBLIC FUNCTIONS - ADMIN
;; ============================================================================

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

