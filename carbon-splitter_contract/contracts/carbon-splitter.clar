;; title: carbon-splitter
;; version: 1.0.0
;; summary: A smart contract for automatically splitting carbon credit payments between multiple beneficiaries
;; description: This contract allows an owner to configure multiple beneficiaries with specific percentage shares,
;;              and automatically distributes incoming carbon credit payments according to those shares.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_PERCENTAGE (err u101))
(define-constant ERR_BENEFICIARY_NOT_FOUND (err u102))
(define-constant ERR_TOTAL_PERCENTAGE_EXCEEDED (err u103))
(define-constant ERR_NO_BENEFICIARIES (err u104))
(define-constant ERR_INVALID_AMOUNT (err u105))
(define-constant ERR_TRANSFER_FAILED (err u106))
(define-constant ERR_BENEFICIARY_ALREADY_EXISTS (err u107))
(define-constant ERR_MAX_BENEFICIARIES_REACHED (err u108))

(define-constant PERCENTAGE_SCALE u10000) ;; Using basis points (100% = 10000)
(define-constant MAX_BENEFICIARIES u50) ;; Maximum number of beneficiaries

;; data vars
;;
(define-data-var total-percentage-allocated uint u0)
(define-data-var beneficiary-list (list 50 principal) (list))

;; data maps
;;
(define-map beneficiaries
  principal
  {
    percentage: uint,
    total-received: uint
  }
)

;; private functions
;;

;; Transfer a beneficiary's share directly from sender
;; @param beneficiary: principal address of the beneficiary
;; @param total-amount: total amount being split
(define-private (transfer-share-from-sender (beneficiary principal) (total-amount uint))
  (match (map-get? beneficiaries beneficiary)
    beneficiary-data
      (let
        (
          (share (/ (* total-amount (get percentage beneficiary-data)) PERCENTAGE_SCALE))
        )
        ;; Transfer share to beneficiary
        (match (stx-transfer? share tx-sender beneficiary)
          success
            (begin
              ;; Update total received
              (map-set beneficiaries beneficiary (merge beneficiary-data {
                total-received: (+ (get total-received beneficiary-data) share)
              }))
              (ok true)
            )
          error ERR_TRANSFER_FAILED
        )
      )
    ERR_BENEFICIARY_NOT_FOUND
  )
)

;; Transfer a beneficiary's share from contract
;; @param beneficiary: principal address of the beneficiary
;; @param total-amount: total amount being split
(define-private (transfer-share-from-contract (beneficiary principal) (total-amount uint))
  (match (map-get? beneficiaries beneficiary)
    beneficiary-data
      (let
        (
          (share (/ (* total-amount (get percentage beneficiary-data)) PERCENTAGE_SCALE))
        )
        ;; Transfer share to beneficiary from contract
        (match (as-contract (stx-transfer? share tx-sender beneficiary))
          success
            (begin
              ;; Update total received
              (map-set beneficiaries beneficiary (merge beneficiary-data {
                total-received: (+ (get total-received beneficiary-data) share)
              }))
              (ok true)
            )
          error ERR_TRANSFER_FAILED
        )
      )
    ERR_BENEFICIARY_NOT_FOUND
  )
)


;; public functions
;;

;; Add a new beneficiary with a specific percentage share
;; @param beneficiary: principal address of the beneficiary
;; @param percentage: percentage share in basis points (e.g., 2500 = 25%)
(define-public (add-beneficiary (beneficiary principal) (percentage uint))
  (let
    (
      (current-total (var-get total-percentage-allocated))
      (new-total (+ current-total percentage))
      (current-list (var-get beneficiary-list))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)

    ;; Validate percentage
    (asserts! (> percentage u0) ERR_INVALID_PERCENTAGE)
    (asserts! (<= new-total PERCENTAGE_SCALE) ERR_TOTAL_PERCENTAGE_EXCEEDED)

    ;; Check beneficiary doesn't already exist
    (asserts! (is-none (map-get? beneficiaries beneficiary)) ERR_BENEFICIARY_ALREADY_EXISTS)

    ;; Check max beneficiaries
    (asserts! (< (len current-list) MAX_BENEFICIARIES) ERR_MAX_BENEFICIARIES_REACHED)

    ;; Add beneficiary
    (map-set beneficiaries beneficiary {
      percentage: percentage,
      total-received: u0
    })

    ;; Add to list
    (var-set beneficiary-list (unwrap-panic (as-max-len? (append current-list beneficiary) u50)))

    ;; Update total
    (var-set total-percentage-allocated new-total)

    (ok true)
  )
)

;; Update an existing beneficiary's percentage
;; @param beneficiary: principal address of the beneficiary
;; @param new-percentage: new percentage share in basis points
(define-public (update-beneficiary-percentage (beneficiary principal) (new-percentage uint))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) ERR_BENEFICIARY_NOT_FOUND))
      (old-percentage (get percentage beneficiary-data))
      (current-total (var-get total-percentage-allocated))
      (new-total (- (+ current-total new-percentage) old-percentage))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)

    ;; Validate new percentage
    (asserts! (> new-percentage u0) ERR_INVALID_PERCENTAGE)
    (asserts! (<= new-total PERCENTAGE_SCALE) ERR_TOTAL_PERCENTAGE_EXCEEDED)

    ;; Update beneficiary
    (map-set beneficiaries beneficiary (merge beneficiary-data {
      percentage: new-percentage
    }))

    ;; Update total
    (var-set total-percentage-allocated new-total)

    (ok true)
  )
)

;; Remove a beneficiary from the split
;; @param beneficiary: principal address of the beneficiary to remove
(define-public (remove-beneficiary (beneficiary principal))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) ERR_BENEFICIARY_NOT_FOUND))
      (percentage (get percentage beneficiary-data))
      (current-total (var-get total-percentage-allocated))
      (current-list (var-get beneficiary-list))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)

    ;; Remove beneficiary
    (map-delete beneficiaries beneficiary)

    ;; Remove from list (filter out the beneficiary)
    (var-set beneficiary-list (filter is-not-removed-beneficiary current-list))

    ;; Update total percentage
    (var-set total-percentage-allocated (- current-total percentage))

    (ok true)
  )
)

;; Helper for filter function - checks if beneficiary is in the map
(define-private (is-not-removed-beneficiary (beneficiary principal))
  (is-some (map-get? beneficiaries beneficiary))
)

;; Direct payment function that accepts a specific amount and distributes from sender
;; @param amount: amount in microSTX to split among beneficiaries
(define-public (split-payment (amount uint))
  (let
    (
      (beneficiary-list-var (var-get beneficiary-list))
    )
    ;; Validate
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> (len beneficiary-list-var) u0) ERR_NO_BENEFICIARIES)

    ;; Distribute to all beneficiaries from sender
    (match (fold transfer-share-from-sender-folder beneficiary-list-var (ok amount))
      success (ok true)
      error (err error)
    )
  )
)

;; Folder function for transferring shares from sender
(define-private (transfer-share-from-sender-folder (beneficiary principal) (previous-result (response uint uint)))
  (match previous-result
    amount
      (match (transfer-share-from-sender beneficiary amount)
        success (ok amount)
        error (err error)
      )
    error (err error)
  )
)

;; Direct payment function that accepts amount to contract first, then distributes
;; @param amount: amount in microSTX to split among beneficiaries
(define-public (receive-and-split (amount uint))
  (let
    (
      (beneficiary-list-var (var-get beneficiary-list))
    )
    ;; Validate
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> (len beneficiary-list-var) u0) ERR_NO_BENEFICIARIES)

    ;; Transfer amount from sender to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Distribute to all beneficiaries from contract
    (match (fold transfer-share-from-contract-folder beneficiary-list-var (ok amount))
      success (ok true)
      error (err error)
    )
  )
)

;; Folder function for transferring shares from contract
(define-private (transfer-share-from-contract-folder (beneficiary principal) (previous-result (response uint uint)))
  (match previous-result
    amount
      (match (transfer-share-from-contract beneficiary amount)
        success (ok amount)
        error (err error)
      )
    error (err error)
  )
)

;; read only functions
;;

;; Get beneficiary information
;; @param beneficiary: principal address to query
(define-read-only (get-beneficiary-info (beneficiary principal))
  (map-get? beneficiaries beneficiary)
)

;; Get total percentage allocated
(define-read-only (get-total-percentage-allocated)
  (ok (var-get total-percentage-allocated))
)

;; Get number of beneficiaries
(define-read-only (get-beneficiary-count)
  (ok (len (var-get beneficiary-list)))
)

;; Get all beneficiaries
(define-read-only (get-all-beneficiaries)
  (ok (var-get beneficiary-list))
)

;; Calculate share amount for a beneficiary
;; @param amount: total amount to split
;; @param beneficiary: principal address of beneficiary
(define-read-only (calculate-share (amount uint) (beneficiary principal))
  (match (map-get? beneficiaries beneficiary)
    beneficiary-data
      (ok (/ (* amount (get percentage beneficiary-data)) PERCENTAGE_SCALE))
    (err ERR_BENEFICIARY_NOT_FOUND)
  )
)

;; Get contract owner
(define-read-only (get-owner)
  (ok CONTRACT_OWNER)
)
