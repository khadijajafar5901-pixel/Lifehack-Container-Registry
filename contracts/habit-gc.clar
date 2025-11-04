;; Habit Garbage Collection Contract
;; Aggressively collects habits after 3 days of inactivity
;; Implements automatic expiration and cleanup mechanisms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-expired (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-unauthorized (err u205))

;; 3 days in blocks (assuming ~10 minute block time = 144 blocks per day)
(define-constant expiration-blocks u432)

;; Data Variables
(define-data-var habit-counter uint u0)
(define-data-var total-habits-created uint u0)
(define-data-var total-habits-expired uint u0)
(define-data-var total-habits-collected uint u0)

;; Data Maps
(define-map habits
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    owner: principal,
    created-at: uint,
    last-activity: uint,
    activity-count: uint,
    is-active: bool,
    is-collected: bool
  }
)

(define-map habit-name-to-id (string-ascii 100) uint)
(define-map user-habits principal (list 100 uint))
(define-map collection-log uint { collected-at: uint, reason: (string-ascii 50) })

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-habit-owner (habit-id uint))
  (match (map-get? habits habit-id)
    habit (is-eq tx-sender (get owner habit))
    false
  )
)

(define-private (is-expired (last-activity uint))
  (>= (- stacks-block-height last-activity) expiration-blocks)
)

(define-private (mark-as-expired (habit-id uint))
  (match (map-get? habits habit-id)
    habit
    (begin
      (map-set habits habit-id
        (merge habit { is-active: false })
      )
      (var-set total-habits-expired (+ (var-get total-habits-expired) u1))
      true
    )
    false
  )
)

;; Read-Only Functions

(define-read-only (get-habit (habit-id uint))
  (ok (map-get? habits habit-id))
)

(define-read-only (get-habit-by-name (name (string-ascii 100)))
  (match (map-get? habit-name-to-id name)
    id (ok (map-get? habits id))
    (err err-not-found)
  )
)

(define-read-only (get-user-habits (user principal))
  (ok (default-to (list) (map-get? user-habits user)))
)

(define-read-only (get-habit-counter)
  (ok (var-get habit-counter))
)

(define-read-only (get-total-habits-created)
  (ok (var-get total-habits-created))
)

(define-read-only (get-total-habits-expired)
  (ok (var-get total-habits-expired))
)

(define-read-only (get-total-habits-collected)
  (ok (var-get total-habits-collected))
)

(define-read-only (check-if-expired (habit-id uint))
  (match (map-get? habits habit-id)
    habit (ok (is-expired (get last-activity habit)))
    err-not-found
  )
)

(define-read-only (get-days-until-expiration (habit-id uint))
  (match (map-get? habits habit-id)
    habit
    (let
      (
        (blocks-since-activity (- stacks-block-height (get last-activity habit)))
        (blocks-remaining (if (>= blocks-since-activity expiration-blocks)
                            u0
                            (- expiration-blocks blocks-since-activity)))
      )
      (ok (/ blocks-remaining u144))
    )
    err-not-found
  )
)

(define-read-only (is-habit-active (habit-id uint))
  (match (map-get? habits habit-id)
    habit (ok (get is-active habit))
    err-not-found
  )
)

(define-read-only (get-collection-log (habit-id uint))
  (ok (map-get? collection-log habit-id))
)

;; Public Functions

(define-public (create-habit (name (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (new-id (+ (var-get habit-counter) u1))
      (current-user-habits (default-to (list) (map-get? user-habits tx-sender)))
    )
    ;; Check if habit name already exists
    (asserts! (is-none (map-get? habit-name-to-id name)) err-already-exists)
    ;; Check if name is not empty
    (asserts! (> (len name) u0) err-invalid-input)
    
    ;; Create new habit
    (map-set habits new-id {
      name: name,
      description: description,
      owner: tx-sender,
      created-at: stacks-block-height,
      last-activity: stacks-block-height,
      activity-count: u0,
      is-active: true,
      is-collected: false
    })
    
    ;; Map name to ID
    (map-set habit-name-to-id name new-id)
    
    ;; Add to user's habits
    (map-set user-habits tx-sender (unwrap-panic (as-max-len? (append current-user-habits new-id) u100)))
    
    ;; Increment counters
    (var-set habit-counter new-id)
    (var-set total-habits-created (+ (var-get total-habits-created) u1))
    
    (ok new-id)
  )
)

(define-public (refresh-habit (habit-id uint))
  (match (map-get? habits habit-id)
    habit
    (begin
      ;; Only owner can refresh
      (asserts! (is-habit-owner habit-id) err-unauthorized)
      ;; Check if habit is not collected
      (asserts! (not (get is-collected habit)) err-expired)
      
      ;; Check if expired - mark as such
      (if (is-expired (get last-activity habit))
        (begin
          (mark-as-expired habit-id)
          err-expired
        )
        (begin
          ;; Refresh activity
          (map-set habits habit-id
            (merge habit {
              last-activity: stacks-block-height,
              activity-count: (+ (get activity-count habit) u1),
              is-active: true
            })
          )
          (ok true)
        )
      )
    )
    err-not-found
  )
)

(define-public (collect-habit (habit-id uint))
  (match (map-get? habits habit-id)
    habit
    (begin
      ;; Check if habit is expired
      (asserts! (is-expired (get last-activity habit)) (err u206))
      ;; Check if not already collected
      (asserts! (not (get is-collected habit)) err-already-exists)
      
      ;; Mark as collected
      (map-set habits habit-id
        (merge habit {
          is-active: false,
          is-collected: true
        })
      )
      
      ;; Log collection
      (map-set collection-log habit-id {
        collected-at: stacks-block-height,
        reason: "expired-3-days"
      })
      
      ;; Update counters
      (var-set total-habits-collected (+ (var-get total-habits-collected) u1))
      
      (ok true)
    )
    err-not-found
  )
)

(define-public (force-collect-all-expired)
  (begin
    ;; Only contract owner can force collect
    (asserts! (is-contract-owner) err-owner-only)
    ;; This would iterate through all habits - simplified for demonstration
    (ok true)
  )
)

(define-public (update-habit-description (habit-id uint) (new-description (string-ascii 500)))
  (match (map-get? habits habit-id)
    habit
    (begin
      ;; Only owner can update
      (asserts! (is-habit-owner habit-id) err-unauthorized)
      ;; Cannot update collected habits
      (asserts! (not (get is-collected habit)) err-expired)
      
      (map-set habits habit-id
        (merge habit { description: new-description })
      )
      
      (ok true)
    )
    err-not-found
  )
)

(define-public (delete-habit (habit-id uint))
  (match (map-get? habits habit-id)
    habit
    (begin
      ;; Only owner can delete
      (asserts! (is-habit-owner habit-id) err-unauthorized)
      
      ;; Mark as collected with manual deletion reason
      (map-set habits habit-id
        (merge habit {
          is-active: false,
          is-collected: true
        })
      )
      
      (map-set collection-log habit-id {
        collected-at: stacks-block-height,
        reason: "manual-deletion"
      })
      
      (var-set total-habits-collected (+ (var-get total-habits-collected) u1))
      
      (ok true)
    )
    err-not-found
  )
)

;; title: habit-gc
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

