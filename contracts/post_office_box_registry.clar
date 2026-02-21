;; title: post_office_box_registry
;; version: 1.0.0
;; summary: Smart contract for Post Office Box Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var box-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map boxes
  { box-id: uint }
  {
    owner: principal,
    street-address: (string-ascii 100),
    city: (string-ascii 50),
    postal-code: (string-ascii 20),
    renter-name: (string-ascii 50),
    is-active: bool,
    created-at: uint,
    renewal-date: uint
  }
)

(define-map box-rentals
  { renter: principal }
  { box-ids: (list 10 uint) }
)

(define-map access-permissions
  { box-id: uint, accessor: principal }
  { has-access: bool, granted-at: uint }
)

(define-public (register-box
  (street-address (string-ascii 100))
  (city (string-ascii 50))
  (postal-code (string-ascii 20))
  (renter-name (string-ascii 50)))
  (let
    ((box-id (+ (var-get box-counter) u1)))
    (map-set boxes
      { box-id: box-id }
      {
        owner: tx-sender,
        street-address: street-address,
        city: city,
        postal-code: postal-code,
        renter-name: renter-name,
        is-active: true,
        created-at: burn-block-height,
        renewal-date: (+ burn-block-height u52560)
      }
    )
    (var-set box-counter box-id)
    (ok box-id)
  )
)

(define-public (renew-box-rental (box-id uint))
  (let
    ((box (map-get? boxes { box-id: box-id })))
    (if (is-none box)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic box)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (ok (map-set boxes
          { box-id: box-id }
          (merge (unwrap-panic box) { renewal-date: (+ burn-block-height u52560) })
        ))
      )
    )
  )
)

(define-public (deactivate-box (box-id uint))
  (let
    ((box (map-get? boxes { box-id: box-id })))
    (if (is-none box)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic box)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (ok (map-set boxes
          { box-id: box-id }
          (merge (unwrap-panic box) { is-active: false })
        ))
      )
    )
  )
)

(define-public (grant-access (box-id uint) (accessor principal))
  (let
    ((box (map-get? boxes { box-id: box-id })))
    (if (is-none box)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic box)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (ok (map-set access-permissions
          { box-id: box-id, accessor: accessor }
          { has-access: true, granted-at: burn-block-height }
        ))
      )
    )
  )
)

(define-public (revoke-access (box-id uint) (accessor principal))
  (let
    ((box (map-get? boxes { box-id: box-id })))
    (if (is-none box)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic box)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (ok (map-set access-permissions
          { box-id: box-id, accessor: accessor }
          { has-access: false, granted-at: burn-block-height }
        ))
      )
    )
  )
)

(define-read-only (get-box-details (box-id uint))
  (map-get? boxes { box-id: box-id })
)

(define-read-only (check-access (box-id uint) (accessor principal))
  (map-get? access-permissions { box-id: box-id, accessor: accessor })
)

(define-read-only (get-total-boxes)
  (ok (var-get box-counter))
)
