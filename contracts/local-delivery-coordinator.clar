;; Local Delivery Coordinator Contract
;; Manages restaurant and driver onboarding, order routing, payment processing, and quality ratings

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-invalid-rating (err u108))

;; User types
(define-constant user-type-restaurant u1)
(define-constant user-type-driver u2)
(define-constant user-type-customer u3)

;; Order statuses
(define-constant status-pending u1)
(define-constant status-accepted u2)
(define-constant status-preparing u3)
(define-constant status-ready u4)
(define-constant status-picked-up u5)
(define-constant status-delivered u6)
(define-constant status-cancelled u7)

;; Delivery methods
(define-constant method-bicycle u1)
(define-constant method-electric u2)
(define-constant method-car u3)

;; Data Variables
(define-data-var next-user-id uint u1)
(define-data-var next-order-id uint u1)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee
(define-data-var minimum-rating uint u30) ;; 3.0 minimum rating

;; Data Maps
(define-map users
  principal
  {
    user-id: uint,
    user-type: uint,
    name: (string-ascii 100),
    verified: bool,
    active: bool,
    total-orders: uint,
    rating-sum: uint,
    rating-count: uint,
    registered-at: uint
  }
)

(define-map restaurants
  principal
  {
    restaurant-name: (string-ascii 100),
    location: (string-ascii 200),
    cuisine-type: (string-ascii 50),
    phone: (string-ascii 20),
    commission-rate: uint,
    total-revenue: uint,
    featured: bool
  }
)

(define-map drivers
  principal
  {
    delivery-method: uint,
    vehicle-info: (string-ascii 100),
    availability: bool,
    total-earnings: uint,
    total-deliveries: uint,
    eco-friendly-bonus: uint
  }
)

(define-map orders
  uint
  {
    order-id: uint,
    customer: principal,
    restaurant: principal,
    driver: (optional principal),
    order-details: (string-ascii 500),
    order-amount: uint,
    delivery-fee: uint,
    tip-amount: uint,
    total-amount: uint,
    status: uint,
    delivery-address: (string-ascii 200),
    created-at: uint,
    accepted-at: uint,
    delivered-at: uint,
    carbon-offset: uint
  }
)

(define-map order-payments
  uint
  {
    order-id: uint,
    amount-escrowed: uint,
    restaurant-payment: uint,
    driver-payment: uint,
    platform-fee: uint,
    payment-released: bool
  }
)

(define-map ratings
  { order-id: uint, rater: principal }
  {
    rating: uint,
    comment: (string-ascii 200),
    rated-at: uint
  }
)

(define-map restaurant-menu-items
  { restaurant: principal, item-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 200),
    price: uint,
    available: bool
  }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-eco-bonus (delivery-method uint) (base-fee uint))
  (if (is-eq delivery-method method-bicycle)
    (/ (* base-fee u20) u100) ;; 20% bonus for bicycle
    (if (is-eq delivery-method method-electric)
      (/ (* base-fee u10) u100) ;; 10% bonus for electric
      u0
    )
  )
)

(define-private (calculate-carbon-offset (delivery-method uint) (distance uint))
  (if (is-eq delivery-method method-car)
    (* distance u30) ;; 0.3 kg CO2 per km for car
    (if (is-eq delivery-method method-electric)
      (* distance u10) ;; 0.1 kg CO2 per km for electric
      u0 ;; 0 for bicycle
    )
  )
)

(define-private (get-average-rating (rating-sum uint) (rating-count uint))
  (if (> rating-count u0)
    (/ rating-sum rating-count)
    u0
  )
)

;; Public Functions - User Management
(define-public (register-user (user-type uint) (name (string-ascii 100)))
  (let
    (
      (user-id (var-get next-user-id))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? users caller)) err-already-exists)
    (asserts! (or (is-eq user-type user-type-restaurant) 
                  (or (is-eq user-type user-type-driver) 
                      (is-eq user-type user-type-customer))) (err u109))
    
    (map-set users caller {
      user-id: user-id,
      user-type: user-type,
      name: name,
      verified: false,
      active: true,
      total-orders: u0,
      rating-sum: u0,
      rating-count: u0,
      registered-at: stacks-block-height
    })
    
    (var-set next-user-id (+ user-id u1))
    (ok user-id)
  )
)

(define-public (verify-user (user principal))
  (let
    (
      (user-data (unwrap! (map-get? users user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set users user (merge user-data { verified: true }))
    (ok true)
  )
)

(define-public (setup-restaurant (restaurant-name (string-ascii 100)) (location (string-ascii 200)) 
                                 (cuisine (string-ascii 50)) (phone (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? users caller) err-not-found))
    )
    (asserts! (is-eq (get user-type user-data) user-type-restaurant) err-unauthorized)
    
    (map-set restaurants caller {
      restaurant-name: restaurant-name,
      location: location,
      cuisine-type: cuisine,
      phone: phone,
      commission-rate: u2,
      total-revenue: u0,
      featured: false
    })
    (ok true)
  )
)

(define-public (setup-driver (delivery-method uint) (vehicle-info (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? users caller) err-not-found))
    )
    (asserts! (is-eq (get user-type user-data) user-type-driver) err-unauthorized)
    (asserts! (get verified user-data) err-not-verified)
    
    (map-set drivers caller {
      delivery-method: delivery-method,
      vehicle-info: vehicle-info,
      availability: true,
      total-earnings: u0,
      total-deliveries: u0,
      eco-friendly-bonus: u0
    })
    (ok true)
  )
)

(define-public (set-driver-availability (available bool))
  (let
    (
      (caller tx-sender)
      (driver-data (unwrap! (map-get? drivers caller) err-not-found))
    )
    (map-set drivers caller (merge driver-data { availability: available }))
    (ok true)
  )
)

;; Public Functions - Menu Management
(define-public (add-menu-item (item-id uint) (name (string-ascii 100)) 
                              (description (string-ascii 200)) (price uint))
  (let
    (
      (caller tx-sender)
      (restaurant-data (unwrap! (map-get? restaurants caller) err-not-found))
    )
    (asserts! (> price u0) err-invalid-amount)
    
    (map-set restaurant-menu-items { restaurant: caller, item-id: item-id } {
      name: name,
      description: description,
      price: price,
      available: true
    })
    (ok true)
  )
)

(define-public (update-item-availability (item-id uint) (available bool))
  (let
    (
      (caller tx-sender)
      (item (unwrap! (map-get? restaurant-menu-items { restaurant: caller, item-id: item-id }) err-not-found))
    )
    (map-set restaurant-menu-items { restaurant: caller, item-id: item-id }
      (merge item { available: available }))
    (ok true)
  )
)

;; Public Functions - Order Management
(define-public (create-order (restaurant principal) (order-details (string-ascii 500)) 
                            (order-amount uint) (delivery-fee uint) (delivery-address (string-ascii 200)))
  (let
    (
      (order-id (var-get next-order-id))
      (caller tx-sender)
      (customer-data (unwrap! (map-get? users caller) err-not-found))
      (restaurant-data (unwrap! (map-get? restaurants restaurant) err-not-found))
      (total-amount (+ order-amount delivery-fee))
    )
    (asserts! (get verified customer-data) err-not-verified)
    (asserts! (> order-amount u0) err-invalid-amount)
    (asserts! (> delivery-fee u0) err-invalid-amount)
    
    (try! (stx-transfer? total-amount caller (as-contract tx-sender)))
    
    (map-set orders order-id {
      order-id: order-id,
      customer: caller,
      restaurant: restaurant,
      driver: none,
      order-details: order-details,
      order-amount: order-amount,
      delivery-fee: delivery-fee,
      tip-amount: u0,
      total-amount: total-amount,
      status: status-pending,
      delivery-address: delivery-address,
      created-at: stacks-block-height,
      accepted-at: u0,
      delivered-at: u0,
      carbon-offset: u0
    })
    
    (map-set order-payments order-id {
      order-id: order-id,
      amount-escrowed: total-amount,
      restaurant-payment: u0,
      driver-payment: u0,
      platform-fee: u0,
      payment-released: false
    })
    
    (var-set next-order-id (+ order-id u1))
    (ok order-id)
  )
)

(define-public (accept-order (order-id uint))
  (let
    (
      (caller tx-sender)
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (restaurant (get restaurant order-data))
    )
    (asserts! (is-eq caller restaurant) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-pending) err-invalid-status)
    
    (map-set orders order-id (merge order-data {
      status: status-accepted,
      accepted-at: stacks-block-height
    }))
    (ok true)
  )
)

(define-public (update-order-status (order-id uint) (new-status uint))
  (let
    (
      (caller tx-sender)
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (restaurant (get restaurant order-data))
    )
    (asserts! (is-eq caller restaurant) err-unauthorized)
    (asserts! (or (is-eq new-status status-preparing) 
                  (is-eq new-status status-ready)) err-invalid-status)
    
    (map-set orders order-id (merge order-data { status: new-status }))
    (ok true)
  )
)

(define-public (accept-delivery (order-id uint))
  (let
    (
      (caller tx-sender)
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (driver-data (unwrap! (map-get? drivers caller) err-not-found))
    )
    (asserts! (get availability driver-data) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-ready) err-invalid-status)
    
    (map-set orders order-id (merge order-data {
      driver: (some caller),
      status: status-picked-up
    }))
    (ok true)
  )
)

(define-public (complete-delivery (order-id uint) (distance uint))
  (let
    (
      (caller tx-sender)
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (driver (unwrap! (get driver order-data) err-not-found))
      (payment-data (unwrap! (map-get? order-payments order-id) err-not-found))
      (driver-data (unwrap! (map-get? drivers driver) err-not-found))
      (restaurant (get restaurant order-data))
      (restaurant-data (unwrap! (map-get? restaurants restaurant) err-not-found))
      (user-data (unwrap! (map-get? users driver) err-not-found))
      
      (platform-fee (calculate-platform-fee (get order-amount order-data)))
      (restaurant-payment (- (get order-amount order-data) platform-fee))
      (eco-bonus (calculate-eco-bonus (get delivery-method driver-data) (get delivery-fee order-data)))
      (driver-payment (+ (get delivery-fee order-data) eco-bonus (get tip-amount order-data)))
      (carbon-offset (calculate-carbon-offset (get delivery-method driver-data) distance))
    )
    (asserts! (is-eq caller driver) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-picked-up) err-invalid-status)
    
    ;; Pay restaurant
    (try! (as-contract (stx-transfer? restaurant-payment tx-sender restaurant)))
    
    ;; Pay driver
    (try! (as-contract (stx-transfer? driver-payment tx-sender driver)))
    
    (map-set orders order-id (merge order-data {
      status: status-delivered,
      delivered-at: stacks-block-height,
      carbon-offset: carbon-offset
    }))
    
    (map-set order-payments order-id (merge payment-data {
      restaurant-payment: restaurant-payment,
      driver-payment: driver-payment,
      platform-fee: platform-fee,
      payment-released: true
    }))
    
    (map-set drivers driver (merge driver-data {
      total-earnings: (+ (get total-earnings driver-data) driver-payment),
      total-deliveries: (+ (get total-deliveries driver-data) u1),
      eco-friendly-bonus: (+ (get eco-friendly-bonus driver-data) eco-bonus)
    }))
    
    (map-set restaurants restaurant (merge restaurant-data {
      total-revenue: (+ (get total-revenue restaurant-data) restaurant-payment)
    }))
    
    (map-set users driver (merge user-data {
      total-orders: (+ (get total-orders user-data) u1)
    }))
    
    (ok true)
  )
)

(define-public (add-tip (order-id uint) (tip-amount uint))
  (let
    (
      (caller tx-sender)
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
    )
    (asserts! (is-eq caller (get customer order-data)) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-picked-up) err-invalid-status)
    (asserts! (> tip-amount u0) err-invalid-amount)
    
    (try! (stx-transfer? tip-amount caller (as-contract tx-sender)))
    
    (map-set orders order-id (merge order-data {
      tip-amount: tip-amount,
      total-amount: (+ (get total-amount order-data) tip-amount)
    }))
    (ok true)
  )
)

(define-public (cancel-order (order-id uint))
  (let
    (
      (caller tx-sender)
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (payment-data (unwrap! (map-get? order-payments order-id) err-not-found))
    )
    (asserts! (is-eq caller (get customer order-data)) err-unauthorized)
    (asserts! (is-eq (get status order-data) status-pending) err-invalid-status)
    
    (try! (as-contract (stx-transfer? (get amount-escrowed payment-data) tx-sender (get customer order-data))))
    
    (map-set orders order-id (merge order-data { status: status-cancelled }))
    (ok true)
  )
)

;; Public Functions - Ratings
(define-public (rate-order (order-id uint) (rating uint) (comment (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (order-data (unwrap! (map-get? orders order-id) err-not-found))
      (is-customer (is-eq caller (get customer order-data)))
      (driver (unwrap! (get driver order-data) err-not-found))
      (restaurant (get restaurant order-data))
    )
    (asserts! (is-eq (get status order-data) status-delivered) err-invalid-status)
    (asserts! (and (>= rating u10) (<= rating u50)) err-invalid-rating)
    
    (map-set ratings { order-id: order-id, rater: caller } {
      rating: rating,
      comment: comment,
      rated-at: stacks-block-height
    })
    
    (if is-customer
      (begin
        ;; Rate both driver and restaurant
        (let
          (
            (driver-user (unwrap! (map-get? users driver) err-not-found))
            (restaurant-user (unwrap! (map-get? users restaurant) err-not-found))
          )
          (map-set users driver (merge driver-user {
            rating-sum: (+ (get rating-sum driver-user) rating),
            rating-count: (+ (get rating-count driver-user) u1)
          }))
          (map-set users restaurant (merge restaurant-user {
            rating-sum: (+ (get rating-sum restaurant-user) rating),
            rating-count: (+ (get rating-count restaurant-user) u1)
          }))
          (ok true)
        )
      )
      (ok true)
    )
  )
)

;; Read-only Functions
(define-read-only (get-user (user principal))
  (map-get? users user)
)

(define-read-only (get-restaurant (restaurant principal))
  (map-get? restaurants restaurant)
)

(define-read-only (get-driver (driver principal))
  (map-get? drivers driver)
)

(define-read-only (get-order (order-id uint))
  (map-get? orders order-id)
)

(define-read-only (get-order-payment (order-id uint))
  (map-get? order-payments order-id)
)

(define-read-only (get-menu-item (restaurant principal) (item-id uint))
  (map-get? restaurant-menu-items { restaurant: restaurant, item-id: item-id })
)

(define-read-only (get-rating (order-id uint) (rater principal))
  (map-get? ratings { order-id: order-id, rater: rater })
)

(define-read-only (get-user-average-rating (user principal))
  (match (map-get? users user)
    user-data (ok (get-average-rating (get rating-sum user-data) (get rating-count user-data)))
    err-not-found
  )
)

;; title: local-delivery-coordinator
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

