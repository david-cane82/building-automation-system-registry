;; title: building_automation_system_registry
;; version: 1.0.0
;; summary: Smart contract for Building Automation System Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-systems uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map systems
  { system-id: uint }
  {
    name: (string-ascii 64),
    building-address: (string-ascii 128),
    owner: principal,
    status: (string-ascii 20),
    created-at: uint,
    last-updated: uint
  }
)

(define-map system-devices
  { system-id: uint, device-id: uint }
  {
    device-name: (string-ascii 64),
    device-type: (string-ascii 32),
    installed-at: uint
  }
)

(define-map system-maintenance
  { system-id: uint }
  {
    last-service-date: uint,
    next-service-date: uint,
    technician: principal
  }
)

(define-public (register-system (name (string-ascii 64)) (address (string-ascii 128)))
  (let ((system-id (+ (var-get total-systems) u1)))
    (if (map-insert systems { system-id: system-id } {
      name: name,
      building-address: address,
      owner: tx-sender,
      status: "active",
      created-at: burn-block-height,
      last-updated: burn-block-height
    })
      (begin
        (var-set total-systems system-id)
        (ok system-id)
      )
      (err ERR-ALREADY-EXISTS)
    )
  )
)

(define-public (add-device (system-id uint) (device-name (string-ascii 64)) (device-type (string-ascii 32)))
  (let ((system (map-get? systems { system-id: system-id })))
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (let ((device-id (+ system-id burn-block-height)))
            (map-set system-devices { system-id: system-id, device-id: device-id } {
              device-name: device-name,
              device-type: device-type,
              installed-at: burn-block-height
            })
            (ok device-id)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-system-status (system-id uint) (new-status (string-ascii 20)))
  (let ((system (map-get? systems { system-id: system-id })))
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (begin
            (map-set systems { system-id: system-id } (merge system-data {
              status: new-status,
              last-updated: burn-block-height
            }))
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (schedule-maintenance (system-id uint) (next-service uint) (technician principal))
  (let ((system (map-get? systems { system-id: system-id })))
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (begin
            (map-set system-maintenance { system-id: system-id } {
              last-service-date: burn-block-height,
              next-service-date: next-service,
              technician: technician
            })
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-system (system-id uint))
  (map-get? systems { system-id: system-id })
)

(define-read-only (get-device (system-id uint) (device-id uint))
  (map-get? system-devices { system-id: system-id, device-id: device-id })
)

(define-read-only (get-maintenance-schedule (system-id uint))
  (map-get? system-maintenance { system-id: system-id })
)

(define-read-only (get-total-systems)
  (ok (var-get total-systems))
)
