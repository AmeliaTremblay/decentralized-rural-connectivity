;; Rural Connectivity Coordinator Smart Contract
;; Manages rural internet infrastructure development, digital literacy training,
;; technology support services, and community networking coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-inactive (err u105))

;; Data Variables
(define-data-var platform-active bool true)
(define-data-var total-projects uint u0)
(define-data-var total-coordinators uint u0)
(define-data-var total-training-sessions uint u0)
(define-data-var total-equipment uint u0)

;; Data Maps

;; Infrastructure Projects
(define-map infrastructure-projects
    uint
    {
        project-name: (string-ascii 150),
        coordinator: principal,
        location: (string-ascii 100),
        project-type: (string-ascii 50),
        budget: uint,
        status: (string-ascii 20),
        start-date: uint,
        completion-percent: uint
    }
)

;; Coordinators
(define-map coordinators
    principal
    {
        name: (string-ascii 100),
        organization: (string-ascii 150),
        expertise: (string-ascii 200),
        active: bool,
        projects-managed: uint,
        registered-at: uint
    }
)

;; Digital Literacy Training
(define-map training-sessions
    uint
    {
        session-title: (string-ascii 150),
        trainer: principal,
        location: (string-ascii 100),
        max-participants: uint,
        enrolled: uint,
        scheduled-date: uint,
        completed: bool
    }
)

;; Technology Support Services
(define-map support-services
    uint
    {
        service-type: (string-ascii 100),
        provider: principal,
        community: (string-ascii 100),
        active: bool,
        requests-handled: uint,
        established-at: uint
    }
)

;; Equipment Inventory
(define-map equipment-inventory
    uint
    {
        equipment-type: (string-ascii 100),
        quantity: uint,
        allocated-to: (string-ascii 100),
        status: (string-ascii 20),
        added-at: uint
    }
)

;; Community Networks
(define-map community-networks
    uint
    {
        network-name: (string-ascii 150),
        community: (string-ascii 100),
        coordinator: principal,
        nodes: uint,
        coverage-area: uint,
        active: bool,
        created-at: uint
    }
)

;; Resource Pool
(define-map resource-pool
    uint
    {
        resource-type: (string-ascii 100),
        amount: uint,
        contributor: principal,
        available: bool,
        contributed-at: uint
    }
)

;; Impact Metrics
(define-map impact-metrics
    uint
    {
        metric-name: (string-ascii 100),
        value: uint,
        community: (string-ascii 100),
        measured-at: uint,
        recorder: principal
    }
)

;; Read-only functions

(define-read-only (get-infrastructure-project (project-id uint))
    (ok (map-get? infrastructure-projects project-id))
)

(define-read-only (get-coordinator (coordinator principal))
    (ok (map-get? coordinators coordinator))
)

(define-read-only (get-training-session (session-id uint))
    (ok (map-get? training-sessions session-id))
)

(define-read-only (get-support-service (service-id uint))
    (ok (map-get? support-services service-id))
)

(define-read-only (get-equipment (equipment-id uint))
    (ok (map-get? equipment-inventory equipment-id))
)

(define-read-only (get-community-network (network-id uint))
    (ok (map-get? community-networks network-id))
)

(define-read-only (get-resource (resource-id uint))
    (ok (map-get? resource-pool resource-id))
)

(define-read-only (get-impact-metric (metric-id uint))
    (ok (map-get? impact-metrics metric-id))
)

(define-read-only (get-platform-stats)
    (ok {
        active: (var-get platform-active),
        total-projects: (var-get total-projects),
        total-coordinators: (var-get total-coordinators),
        total-training: (var-get total-training-sessions),
        total-equipment: (var-get total-equipment)
    })
)

;; Public functions

;; Register as coordinator
(define-public (register-coordinator (name (string-ascii 100)) (organization (string-ascii 150)) (expertise (string-ascii 200)))
    (begin
        (asserts! (var-get platform-active) err-inactive)
        (asserts! (is-none (map-get? coordinators tx-sender)) err-already-exists)
        
        (map-set coordinators tx-sender {
            name: name,
            organization: organization,
            expertise: expertise,
            active: true,
            projects-managed: u0,
            registered-at: stacks-block-height
        })
        
        (var-set total-coordinators (+ (var-get total-coordinators) u1))
        (ok true)
    )
)

;; Create infrastructure project
(define-public (create-infrastructure-project (project-name (string-ascii 150)) (location (string-ascii 100)) (project-type (string-ascii 50)) (budget uint))
    (let
        (
            (project-id (+ (var-get total-projects) u1))
            (coordinator-data (unwrap! (map-get? coordinators tx-sender) err-not-found))
        )
        (asserts! (get active coordinator-data) err-unauthorized)
        (asserts! (> budget u0) err-invalid-input)
        
        (map-set infrastructure-projects project-id {
            project-name: project-name,
            coordinator: tx-sender,
            location: location,
            project-type: project-type,
            budget: budget,
            status: "planned",
            start-date: stacks-block-height,
            completion-percent: u0
        })
        
        (map-set coordinators tx-sender
            (merge coordinator-data {
                projects-managed: (+ (get projects-managed coordinator-data) u1)
            })
        )
        
        (var-set total-projects project-id)
        (ok project-id)
    )
)

;; Update project status
(define-public (update-project-status (project-id uint) (status (string-ascii 20)) (completion-percent uint))
    (let
        (
            (project (unwrap! (map-get? infrastructure-projects project-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get coordinator project)) err-unauthorized)
        (asserts! (<= completion-percent u100) err-invalid-input)
        
        (map-set infrastructure-projects project-id
            (merge project {
                status: status,
                completion-percent: completion-percent
            })
        )
        
        (ok true)
    )
)

;; Schedule training session
(define-public (schedule-training (session-title (string-ascii 150)) (location (string-ascii 100)) (max-participants uint) (scheduled-date uint))
    (let
        (
            (session-id (+ (var-get total-training-sessions) u1))
            (coordinator-data (unwrap! (map-get? coordinators tx-sender) err-not-found))
        )
        (asserts! (get active coordinator-data) err-unauthorized)
        (asserts! (> max-participants u0) err-invalid-input)
        
        (map-set training-sessions session-id {
            session-title: session-title,
            trainer: tx-sender,
            location: location,
            max-participants: max-participants,
            enrolled: u0,
            scheduled-date: scheduled-date,
            completed: false
        })
        
        (var-set total-training-sessions session-id)
        (ok session-id)
    )
)

;; Enroll in training
(define-public (enroll-training (session-id uint))
    (let
        (
            (session (unwrap! (map-get? training-sessions session-id) err-not-found))
            (current-enrolled (get enrolled session))
        )
        (asserts! (not (get completed session)) err-invalid-input)
        (asserts! (< current-enrolled (get max-participants session)) err-invalid-input)
        
        (map-set training-sessions session-id
            (merge session {
                enrolled: (+ current-enrolled u1)
            })
        )
        
        (ok true)
    )
)

;; Register support service
(define-public (register-support-service (service-type (string-ascii 100)) (community (string-ascii 100)))
    (let
        (
            (service-id (+ (var-get total-training-sessions) u1))
            (coordinator-data (unwrap! (map-get? coordinators tx-sender) err-not-found))
        )
        (asserts! (get active coordinator-data) err-unauthorized)
        
        (map-set support-services service-id {
            service-type: service-type,
            provider: tx-sender,
            community: community,
            active: true,
            requests-handled: u0,
            established-at: stacks-block-height
        })
        
        (ok service-id)
    )
)

;; Add equipment to inventory
(define-public (add-equipment (equipment-type (string-ascii 100)) (quantity uint) (allocated-to (string-ascii 100)))
    (let
        (
            (equipment-id (+ (var-get total-equipment) u1))
        )
        (asserts! (var-get platform-active) err-inactive)
        (asserts! (> quantity u0) err-invalid-input)
        
        (map-set equipment-inventory equipment-id {
            equipment-type: equipment-type,
            quantity: quantity,
            allocated-to: allocated-to,
            status: "available",
            added-at: stacks-block-height
        })
        
        (var-set total-equipment (+ (var-get total-equipment) quantity))
        (ok equipment-id)
    )
)

;; Create community network
(define-public (create-community-network (network-name (string-ascii 150)) (community (string-ascii 100)) (coverage-area uint))
    (let
        (
            (network-id (+ (var-get total-projects) u1))
            (coordinator-data (unwrap! (map-get? coordinators tx-sender) err-not-found))
        )
        (asserts! (get active coordinator-data) err-unauthorized)
        
        (map-set community-networks network-id {
            network-name: network-name,
            community: community,
            coordinator: tx-sender,
            nodes: u0,
            coverage-area: coverage-area,
            active: true,
            created-at: stacks-block-height
        })
        
        (ok network-id)
    )
)

;; Contribute to resource pool
(define-public (contribute-resource (resource-type (string-ascii 100)) (amount uint))
    (let
        (
            (resource-id (+ (var-get total-projects) u1))
        )
        (asserts! (var-get platform-active) err-inactive)
        (asserts! (> amount u0) err-invalid-input)
        
        (map-set resource-pool resource-id {
            resource-type: resource-type,
            amount: amount,
            contributor: tx-sender,
            available: true,
            contributed-at: stacks-block-height
        })
        
        (ok resource-id)
    )
)

;; Record impact metric
(define-public (record-impact-metric (metric-name (string-ascii 100)) (value uint) (community (string-ascii 100)))
    (let
        (
            (metric-id (+ (var-get total-projects) u1))
            (coordinator-data (unwrap! (map-get? coordinators tx-sender) err-not-found))
        )
        (asserts! (get active coordinator-data) err-unauthorized)
        
        (map-set impact-metrics metric-id {
            metric-name: metric-name,
            value: value,
            community: community,
            measured-at: stacks-block-height,
            recorder: tx-sender
        })
        
        (ok metric-id)
    )
)

;; Admin: Toggle platform
(define-public (toggle-platform)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set platform-active (not (var-get platform-active)))
        (ok (var-get platform-active))
    )
)

;; Admin: Update coordinator status
(define-public (update-coordinator-status (coordinator principal) (active bool))
    (let
        (
            (coordinator-data (unwrap! (map-get? coordinators coordinator) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set coordinators coordinator
            (merge coordinator-data { active: active })
        )
        (ok true)
    )
)

