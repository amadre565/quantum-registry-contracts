;; prismatic-learning-system

;; =========================================
;; Administrative Authority Definition
;; =========================================
(define-constant NEXUS-ADMINISTRATOR tx-sender)

;; =========================================
;; System Status and Error Handling Codes
;; =========================================
(define-constant ERR-NEXUS-ENTRY-ALREADY-EXISTS (err u302))
(define-constant ERR-NEXUS-ENTRY-NOT-LOCATED (err u301))
(define-constant ERR-QUANTUM-SCALE-OUT-OF-BOUNDS (err u304))
(define-constant ERR-DISCOVERY-TITLE-FORMAT-VIOLATION (err u303))
(define-constant ERR-ACCESS-DENIED-INSUFFICIENT-RIGHTS (err u305))
(define-constant ERR-INVALID-RECIPIENT-DESIGNATION (err u306))
(define-constant ERR-ADMINISTRATOR-PRIVILEGE-REQUIRED (err u307))
(define-constant ERR-VIEWING-PERMISSIONS-DENIED (err u308))

;; =========================================
;; State Variables for System Tracking
;; =========================================
(define-data-var global-discovery-sequence uint u0)

;; =========================================
;; Data Structure Definitions
;; =========================================
;; Registry for quantum discovery entries with comprehensive metadata
(define-map quantum-discoveries-ledger
  { discovery-identifier: uint }
  {
    discovery-title: (string-ascii 64),
    primary-researcher: principal,
    quantum-scale-rating: uint,
    timestamp-recorded: uint,
    research-annotations: (string-ascii 128),
    scientific-categories: (list 10 (string-ascii 32))
  }
)

;; Authorization matrix for viewing quantum discoveries
(define-map researcher-viewing-rights
  { discovery-identifier: uint, authorized-viewer: principal }
  { viewing-permitted: bool }
)

;; =========================================
;; Validation and Utility Functions
;; =========================================
;; Determines if quantum discovery record exists in ledger
(define-private (quantum-record-exists? (discovery-identifier uint))
  (is-some (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier }))
)

;; Confirms researcher identity matches original discoverer
(define-private (validate-original-researcher? (discovery-identifier uint) (researcher-identity principal))
  (match (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier })
    discovery-data (is-eq (get primary-researcher discovery-data) researcher-identity)
    false
  )
)

;; Ensures string content meets specified length boundaries
(define-private (check-string-boundaries (content (string-ascii 64)) (minimum-chars uint) (maximum-chars uint))
  (and 
    (>= (len content) minimum-chars)
    (<= (len content) maximum-chars)
  )
)

;; Advances discovery sequence counter and returns previous value
(define-private (advance-sequence-counter)
  (let ((current-counter (var-get global-discovery-sequence)))
    (var-set global-discovery-sequence (+ current-counter u1))
    (ok current-counter)
  )
)

;; Extracts quantum scale measurement from discovery record
(define-private (extract-quantum-scale (discovery-identifier uint))
  (default-to u0 
    (get quantum-scale-rating 
      (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier })
    )
  )
)

;; Validates individual scientific category descriptor
(define-private (validate-category-descriptor? (category-name (string-ascii 32)))
  (and 
    (> (len category-name) u0)
    (< (len category-name) u33)
  )
)

;; Comprehensive validation for scientific category list
(define-private (validate-complete-category-set? (category-collection (list 10 (string-ascii 32))))
  (and
    (> (len category-collection) u0)
    (<= (len category-collection) u10)
    (is-eq (len (filter validate-category-descriptor? category-collection)) (len category-collection))
  )
)

;; =========================================
;; Primary Registry Operations
;; =========================================
;; Creates new quantum discovery entry in the nexus registry
(define-public (register-quantum-discovery (discovery-title (string-ascii 64)) (quantum-scale-rating uint) (research-annotations (string-ascii 128)) (scientific-categories (list 10 (string-ascii 32))))
  (let
    (
      (assigned-discovery-id (+ (var-get global-discovery-sequence) u1))
    )
    ;; Execute complete input validation protocol
    (asserts! (and (> (len discovery-title) u0) (< (len discovery-title) u65)) ERR-DISCOVERY-TITLE-FORMAT-VIOLATION)
    (asserts! (and (> quantum-scale-rating u0) (< quantum-scale-rating u1000000000)) ERR-QUANTUM-SCALE-OUT-OF-BOUNDS)
    (asserts! (and (> (len research-annotations) u0) (< (len research-annotations) u129)) ERR-DISCOVERY-TITLE-FORMAT-VIOLATION)
    (asserts! (validate-complete-category-set? scientific-categories) ERR-DISCOVERY-TITLE-FORMAT-VIOLATION)

    ;; Insert comprehensive discovery record into quantum ledger
    (map-insert quantum-discoveries-ledger
      { discovery-identifier: assigned-discovery-id }
      {
        discovery-title: discovery-title,
        primary-researcher: tx-sender,
        quantum-scale-rating: quantum-scale-rating,
        timestamp-recorded: block-height,
        research-annotations: research-annotations,
        scientific-categories: scientific-categories
      }
    )

    ;; Establish viewing privileges for primary researcher
    (map-insert researcher-viewing-rights
      { discovery-identifier: assigned-discovery-id, authorized-viewer: tx-sender }
      { viewing-permitted: true }
    )

    ;; Update global sequence tracking mechanism
    (var-set global-discovery-sequence assigned-discovery-id)
    (ok assigned-discovery-id)
  )
)

;; =========================================
;; Data Access and Retrieval Functions  
;; =========================================
;; Retrieves research annotations from quantum discovery record
(define-public (retrieve-research-annotations (discovery-identifier uint))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier }) ERR-NEXUS-ENTRY-NOT-LOCATED))
    )
    (ok (get research-annotations discovery-data))
  )
)

;; Confirms researcher viewing authorization status
(define-public (confirm-viewing-authorization (discovery-identifier uint) (researcher-identity principal))
  (let
    (
      (authorization-status (map-get? researcher-viewing-rights { discovery-identifier: discovery-identifier, authorized-viewer: researcher-identity }))
    )
    (ok (is-some authorization-status))
  )
)

;; Calculates total scientific categories for discovery entry
(define-public (calculate-category-count (discovery-identifier uint))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier }) ERR-NEXUS-ENTRY-NOT-LOCATED))
    )
    (ok (len (get scientific-categories discovery-data)))
  )
)

;; Validates discovery title formatting requirements
(define-public (validate-title-format (discovery-title (string-ascii 64)))
  (ok (and (> (len discovery-title) u0) (<= (len discovery-title) u64)))
)

;; =========================================
;; Administrative Modification Functions
;; =========================================
;; Reassigns primary researcher attribution for discovery
(define-public (reassign-researcher-attribution (discovery-identifier uint) (replacement-researcher principal))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier }) ERR-NEXUS-ENTRY-NOT-LOCATED))
    )
    (asserts! (quantum-record-exists? discovery-identifier) ERR-NEXUS-ENTRY-NOT-LOCATED)
    (asserts! (is-eq (get primary-researcher discovery-data) tx-sender) ERR-ACCESS-DENIED-INSUFFICIENT-RIGHTS)

    ;; Execute researcher attribution modification
    (map-set quantum-discoveries-ledger
      { discovery-identifier: discovery-identifier }
      (merge discovery-data { primary-researcher: replacement-researcher })
    )
    (ok true)
  )
)

;; Comprehensive modification of quantum discovery metadata
(define-public (modify-discovery-metadata (discovery-identifier uint) (updated-title (string-ascii 64)) (updated-scale-rating uint) (updated-annotations (string-ascii 128)) (updated-categories (list 10 (string-ascii 32))))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier }) ERR-NEXUS-ENTRY-NOT-LOCATED))
    )
    ;; Execute authorization and input validation checks
    (asserts! (quantum-record-exists? discovery-identifier) ERR-NEXUS-ENTRY-NOT-LOCATED)
    (asserts! (is-eq (get primary-researcher discovery-data) tx-sender) ERR-ACCESS-DENIED-INSUFFICIENT-RIGHTS)
    (asserts! (and (> (len updated-title) u0) (< (len updated-title) u65)) ERR-DISCOVERY-TITLE-FORMAT-VIOLATION)
    (asserts! (and (> updated-scale-rating u0) (< updated-scale-rating u1000000000)) ERR-QUANTUM-SCALE-OUT-OF-BOUNDS)
    (asserts! (and (> (len updated-annotations) u0) (< (len updated-annotations) u129)) ERR-DISCOVERY-TITLE-FORMAT-VIOLATION)
    (asserts! (validate-complete-category-set? updated-categories) ERR-DISCOVERY-TITLE-FORMAT-VIOLATION)

    ;; Execute comprehensive record modification operation
    (map-set quantum-discoveries-ledger
      { discovery-identifier: discovery-identifier }
      (merge discovery-data { 
        discovery-title: updated-title, 
        quantum-scale-rating: updated-scale-rating, 
        research-annotations: updated-annotations, 
        scientific-categories: updated-categories 
      })
    )
    (ok true)
  )
)

;; Permanently removes quantum discovery from registry system
(define-public (remove-quantum-discovery (discovery-identifier uint))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-discoveries-ledger { discovery-identifier: discovery-identifier }) ERR-NEXUS-ENTRY-NOT-LOCATED))
    )
    (asserts! (quantum-record-exists? discovery-identifier) ERR-NEXUS-ENTRY-NOT-LOCATED)
    (asserts! (is-eq (get primary-researcher discovery-data) tx-sender) ERR-ACCESS-DENIED-INSUFFICIENT-RIGHTS)

    ;; Execute permanent record removal from quantum ledger
    (map-delete quantum-discoveries-ledger { discovery-identifier: discovery-identifier })
    (ok true)
  )
)

