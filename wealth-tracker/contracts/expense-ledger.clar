;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-invalid-amount (err u101))
(define-constant err-invalid-category (err u102))
(define-constant err-budget-exceeded (err u103))
(define-constant err-not-found (err u104))
(define-constant err-already-exists (err u105))

;; Data Variables
(define-data-var next-expense-id uint u1)
(define-data-var next-category-id uint u1)

;; Data Maps
(define-map expenses
  uint
  {
    user: principal,
    amount: uint,
    category-id: uint,
    description: (string-ascii 100),
    timestamp: uint,
    is-recurring: bool
  }
)

(define-map categories
  uint
  {
    name: (string-ascii 50),
    created-by: principal,
    is-active: bool
  }
)

(define-map user-budgets
  { user: principal, category-id: uint }
  {
    monthly-limit: uint,
    current-month: uint,
    spent-this-month: uint
  }
)

(define-map user-expense-list
  { user: principal, expense-id: uint }
  bool
)

(define-map monthly-totals
  { user: principal, month: uint, category-id: uint }
  uint
)

;; Helper Functions
(define-private (get-current-month)
  (/ stacks-block-height u4320)) ;; Approximately 30 days in blocks

;; Category Management
(define-public (create-category (name (string-ascii 50)))
  (let
    ((category-id (var-get next-category-id)))
    (asserts! (> (len name) u0) err-invalid-category)
    (map-set categories category-id {
      name: name,
      created-by: tx-sender,
      is-active: true
    })
    (var-set next-category-id (+ category-id u1))
    (ok category-id)))

(define-public (toggle-category (category-id uint))
  (let
    ((category (unwrap! (map-get? categories category-id) err-not-found)))
    (asserts! (is-eq (get created-by category) tx-sender) err-unauthorized)
    (map-set categories category-id (merge category { is-active: (not (get is-active category)) }))
    (ok true)))

;; Budget Management
(define-public (set-budget (category-id uint) (monthly-limit uint))
  (let
    ((current-month (get-current-month))
     (category (unwrap! (map-get? categories category-id) err-not-found)))
    (asserts! (> monthly-limit u0) err-invalid-amount)
    (asserts! (get is-active category) err-invalid-category)
    (map-set user-budgets { user: tx-sender, category-id: category-id } {
      monthly-limit: monthly-limit,
      current-month: current-month,
      spent-this-month: u0
    })
    (ok true)))

(define-public (update-budget (category-id uint) (new-limit uint))
  (let
    ((budget-key { user: tx-sender, category-id: category-id })
     (existing-budget (unwrap! (map-get? user-budgets budget-key) err-not-found)))
    (asserts! (> new-limit u0) err-invalid-amount)
    (map-set user-budgets budget-key (merge existing-budget { monthly-limit: new-limit }))
    (ok true)))

;; Expense Tracking
(define-public (add-expense (amount uint) (category-id uint) (description (string-ascii 100)) (is-recurring bool))
  (let
    (
      (expense-id (var-get next-expense-id))
      (current-month (get-current-month))
      (category (unwrap! (map-get? categories category-id) err-not-found))
      (budget-key { user: tx-sender, category-id: category-id })
      (budget (map-get? user-budgets budget-key))
      (month-key { user: tx-sender, month: current-month, category-id: category-id })
      (current-monthly-total (default-to u0 (map-get? monthly-totals month-key)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active category) err-invalid-category)
    
    ;; Check budget if exists
    (match budget
      budget-data
        (let
          ((new-spent (+ (get spent-this-month budget-data) amount)))
          (asserts! (<= new-spent (get monthly-limit budget-data)) err-budget-exceeded)
          (if (is-eq (get current-month budget-data) current-month)
            (map-set user-budgets budget-key (merge budget-data { spent-this-month: new-spent }))
            (map-set user-budgets budget-key {
              monthly-limit: (get monthly-limit budget-data),
              current-month: current-month,
              spent-this-month: amount
            })))
      true)
    
    ;; Record expense
    (map-set expenses expense-id {
      user: tx-sender,
      amount: amount,
      category-id: category-id,
      description: description,
      timestamp: stacks-block-height,
      is-recurring: is-recurring
    })
    
    ;; Update monthly total
    (map-set monthly-totals month-key (+ current-monthly-total amount))
    
    ;; Track user's expense
    (map-set user-expense-list { user: tx-sender, expense-id: expense-id } true)
    
    (var-set next-expense-id (+ expense-id u1))
    (ok expense-id)))

(define-public (delete-expense (expense-id uint))
  (let
    ((expense (unwrap! (map-get? expenses expense-id) err-not-found)))
    (asserts! (is-eq (get user expense) tx-sender) err-unauthorized)
    (map-delete expenses expense-id)
    (map-delete user-expense-list { user: tx-sender, expense-id: expense-id })
    (ok true)))

;; Read-Only Functions
(define-read-only (get-expense (expense-id uint))
  (ok (map-get? expenses expense-id)))

(define-read-only (get-category (category-id uint))
  (ok (map-get? categories category-id)))

(define-read-only (get-budget (user principal) (category-id uint))
  (ok (map-get? user-budgets { user: user, category-id: category-id })))

(define-read-only (get-monthly-spending (user principal) (category-id uint))
  (let
    ((current-month (get-current-month))
     (month-key { user: user, month: current-month, category-id: category-id }))
    (ok (default-to u0 (map-get? monthly-totals month-key)))))

(define-read-only (get-budget-status (user principal) (category-id uint))
  (let
    ((budget (map-get? user-budgets { user: user, category-id: category-id }))
     (current-month (get-current-month)))
    (match budget
      budget-data
        (ok (some {
          monthly-limit: (get monthly-limit budget-data),
          spent: (if (is-eq (get current-month budget-data) current-month)
                   (get spent-this-month budget-data)
                   u0),
          remaining: (if (is-eq (get current-month budget-data) current-month)
                      (- (get monthly-limit budget-data) (get spent-this-month budget-data))
                      (get monthly-limit budget-data)),
          percentage-used: (if (is-eq (get current-month budget-data) current-month)
                            (/ (* (get spent-this-month budget-data) u100) (get monthly-limit budget-data))
                            u0)
        }))
      (ok none))))

(define-read-only (check-expense-exists (user principal) (expense-id uint))
  (ok (default-to false (map-get? user-expense-list { user: user, expense-id: expense-id }))))

(define-read-only (get-total-expenses-count)
  (ok (- (var-get next-expense-id) u1)))

(define-read-only (get-total-categories-count)
  (ok (- (var-get next-category-id) u1)))