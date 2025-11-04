;; Morning Routine Image Contract
;; Manages container images with snooze functionality and routine tracking
;; Ships with ENTRYPOINT='snooze'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var image-counter uint u0)
(define-data-var total-pulls uint u0)
(define-data-var total-snoozes uint u0)

;; Data Maps
(define-map images
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    entrypoint: (string-ascii 50),
    owner: principal,
    snooze-count: uint,
    pull-count: uint,
    created-at: uint,
    last-pulled: uint,
    is-active: bool
  }
)

(define-map image-name-to-id (string-ascii 100) uint)
(define-map user-images principal (list 100 uint))

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-image-owner (image-id uint))
  (match (map-get? images image-id)
    image (is-eq tx-sender (get owner image))
    false
  )
)

;; Read-Only Functions

(define-read-only (get-image (image-id uint))
  (ok (map-get? images image-id))
)

(define-read-only (get-image-by-name (name (string-ascii 100)))
  (match (map-get? image-name-to-id name)
    id (ok (map-get? images id))
    (err err-not-found)
  )
)

(define-read-only (get-user-images (user principal))
  (ok (default-to (list) (map-get? user-images user)))
)

(define-read-only (get-image-counter)
  (ok (var-get image-counter))
)

(define-read-only (get-total-pulls)
  (ok (var-get total-pulls))
)

(define-read-only (get-total-snoozes)
  (ok (var-get total-snoozes))
)

(define-read-only (get-snooze-count (image-id uint))
  (match (map-get? images image-id)
    image (ok (get snooze-count image))
    err-not-found
  )
)

(define-read-only (get-pull-count (image-id uint))
  (match (map-get? images image-id)
    image (ok (get pull-count image))
    err-not-found
  )
)

(define-read-only (is-image-active (image-id uint))
  (match (map-get? images image-id)
    image (ok (get is-active image))
    err-not-found
  )
)

;; Public Functions

(define-public (register-image (name (string-ascii 100)) (description (string-ascii 500)) (entrypoint (string-ascii 50)))
  (let
    (
      (new-id (+ (var-get image-counter) u1))
      (current-user-images (default-to (list) (map-get? user-images tx-sender)))
    )
    ;; Check if image name already exists
    (asserts! (is-none (map-get? image-name-to-id name)) err-already-exists)
    ;; Check if name is not empty
    (asserts! (> (len name) u0) err-invalid-input)
    
    ;; Create new image
    (map-set images new-id {
      name: name,
      description: description,
      entrypoint: entrypoint,
      owner: tx-sender,
      snooze-count: u0,
      pull-count: u0,
      created-at: stacks-block-height,
      last-pulled: u0,
      is-active: true
    })
    
    ;; Map name to ID
    (map-set image-name-to-id name new-id)
    
    ;; Add to user's images
    (map-set user-images tx-sender (unwrap-panic (as-max-len? (append current-user-images new-id) u100)))
    
    ;; Increment counter
    (var-set image-counter new-id)
    
    (ok new-id)
  )
)

(define-public (pull-image (image-id uint))
  (match (map-get? images image-id)
    image
    (begin
      ;; Check if image is active
      (asserts! (get is-active image) err-not-found)
      
      ;; Update image pull stats
      (map-set images image-id
        (merge image {
          pull-count: (+ (get pull-count image) u1),
          last-pulled: stacks-block-height
        })
      )
      
      ;; Update global pull count
      (var-set total-pulls (+ (var-get total-pulls) u1))
      
      (ok true)
    )
    err-not-found
  )
)

(define-public (snooze-image (image-id uint))
  (match (map-get? images image-id)
    image
    (begin
      ;; Check if image is active
      (asserts! (get is-active image) err-not-found)
      
      ;; Update snooze count
      (map-set images image-id
        (merge image {
          snooze-count: (+ (get snooze-count image) u1)
        })
      )
      
      ;; Update global snooze count
      (var-set total-snoozes (+ (var-get total-snoozes) u1))
      
      (ok true)
    )
    err-not-found
  )
)

(define-public (update-image-status (image-id uint) (active bool))
  (match (map-get? images image-id)
    image
    (begin
      ;; Only owner can update status
      (asserts! (is-image-owner image-id) err-unauthorized)
      
      (map-set images image-id
        (merge image { is-active: active })
      )
      
      (ok true)
    )
    err-not-found
  )
)

(define-public (update-image-description (image-id uint) (new-description (string-ascii 500)))
  (match (map-get? images image-id)
    image
    (begin
      ;; Only owner can update description
      (asserts! (is-image-owner image-id) err-unauthorized)
      
      (map-set images image-id
        (merge image { description: new-description })
      )
      
      (ok true)
    )
    err-not-found
  )
)

(define-public (transfer-image-ownership (image-id uint) (new-owner principal))
  (match (map-get? images image-id)
    image
    (begin
      ;; Only current owner can transfer
      (asserts! (is-image-owner image-id) err-unauthorized)
      
      (map-set images image-id
        (merge image { owner: new-owner })
      )
      
      (ok true)
    )
    err-not-found
  )
)

;; title: morning-routine-image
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

