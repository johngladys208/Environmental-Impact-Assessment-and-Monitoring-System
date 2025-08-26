;; Environmental Impact Assessment Contract
;; Manages baseline studies, impact assessments, and mitigation measures

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ASSESSMENT-NOT-FOUND (err u201))
(define-constant ERR-INVALID-INPUT (err u202))
(define-constant ERR-INVALID-SCORE (err u203))
(define-constant ERR-INVALID-CATEGORY (err u204))
(define-constant ERR-PROJECT-NOT-FOUND (err u205))

;; Data Variables
(define-data-var assessment-counter uint u0)
(define-data-var mitigation-counter uint u0)

;; Data Maps
(define-map baseline-studies
  { project-id: uint, category: (string-ascii 50) }
  {
    description: (string-ascii 500),
    baseline-value: uint,
    measurement-unit: (string-ascii 20),
    study-date: uint,
    assessor: principal,
    verified: bool
  }
)

(define-map impact-assessments
  { assessment-id: uint }
  {
    project-id: uint,
    category: (string-ascii 50),
    impact-type: (string-ascii 50),
    severity-score: uint,
    probability-score: uint,
    duration: (string-ascii 20),
    description: (string-ascii 500),
    assessed-by: principal,
    assessment-date: uint,
    status: (string-ascii 20)
  }
)

(define-map mitigation-measures
  { mitigation-id: uint }
  {
    assessment-id: uint,
    measure-type: (string-ascii 50),
    description: (string-ascii 500),
    implementation-cost: uint,
    effectiveness-score: uint,
    timeline: uint,
    responsible-party: principal,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map assessment-approvals
  { assessment-id: uint, approver: principal }
  { approved: bool, approval-date: uint, comments: (string-ascii 300) }
)

;; Private Functions
(define-private (validate-impact-category (category (string-ascii 50)))
  (or
    (is-eq category "air-quality")
    (is-eq category "water-quality")
    (is-eq category "soil-contamination")
    (is-eq category "noise-pollution")
    (is-eq category "biodiversity")
    (is-eq category "waste-management")
    (is-eq category "energy-consumption")
    (is-eq category "carbon-emissions")
  )
)

(define-private (validate-impact-type (impact-type (string-ascii 50)))
  (or
    (is-eq impact-type "direct")
    (is-eq impact-type "indirect")
    (is-eq impact-type "cumulative")
    (is-eq impact-type "temporary")
    (is-eq impact-type "permanent")
  )
)

(define-private (validate-severity-score (score uint))
  (and (>= score u1) (<= score u5))
)

(define-private (validate-probability-score (score uint))
  (and (>= score u1) (<= score u5))
)

(define-private (validate-effectiveness-score (score uint))
  (and (>= score u1) (<= score u10))
)

(define-private (calculate-risk-score (severity uint) (probability uint))
  (* severity probability)
)

;; Public Functions

;; Record baseline environmental study
(define-public (record-baseline-study
  (project-id uint)
  (category (string-ascii 50))
  (description (string-ascii 500))
  (baseline-value uint)
  (measurement-unit (string-ascii 20))
)
  (let
    (
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (validate-impact-category category) ERR-INVALID-CATEGORY)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len measurement-unit) u0) ERR-INVALID-INPUT)

    ;; Check if user has access to project (would need to call core contract)
    ;; For now, allowing any authenticated user

    (map-set baseline-studies
      { project-id: project-id, category: category }
      {
        description: description,
        baseline-value: baseline-value,
        measurement-unit: measurement-unit,
        study-date: current-time,
        assessor: tx-sender,
        verified: false
      }
    )
    (ok true)
  )
)

;; Submit impact assessment
(define-public (submit-impact-assessment
  (project-id uint)
  (category (string-ascii 50))
  (impact-type (string-ascii 50))
  (severity-score uint)
  (probability-score uint)
  (duration (string-ascii 20))
  (description (string-ascii 500))
)
  (let
    (
      (assessment-id (+ (var-get assessment-counter) u1))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      (risk-score (calculate-risk-score severity-score probability-score))
    )
    (asserts! (validate-impact-category category) ERR-INVALID-CATEGORY)
    (asserts! (validate-impact-type impact-type) ERR-INVALID-INPUT)
    (asserts! (validate-severity-score severity-score) ERR-INVALID-SCORE)
    (asserts! (validate-probability-score probability-score) ERR-INVALID-SCORE)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)

    (map-set impact-assessments
      { assessment-id: assessment-id }
      {
        project-id: project-id,
        category: category,
        impact-type: impact-type,
        severity-score: severity-score,
        probability-score: probability-score,
        duration: duration,
        description: description,
        assessed-by: tx-sender,
        assessment-date: current-time,
        status: "pending"
      }
    )

    (var-set assessment-counter assessment-id)
    (ok assessment-id)
  )
)

;; Add mitigation measure
(define-public (add-mitigation-measure
  (assessment-id uint)
  (measure-type (string-ascii 50))
  (description (string-ascii 500))
  (implementation-cost uint)
  (effectiveness-score uint)
  (timeline uint)
  (responsible-party principal)
)
  (let
    (
      (mitigation-id (+ (var-get mitigation-counter) u1))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (is-some (map-get? impact-assessments { assessment-id: assessment-id })) ERR-ASSESSMENT-NOT-FOUND)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (validate-effectiveness-score effectiveness-score) ERR-INVALID-SCORE)
    (asserts! (> timeline u0) ERR-INVALID-INPUT)

    (map-set mitigation-measures
      { mitigation-id: mitigation-id }
      {
        assessment-id: assessment-id,
        measure-type: measure-type,
        description: description,
        implementation-cost: implementation-cost,
        effectiveness-score: effectiveness-score,
        timeline: timeline,
        responsible-party: responsible-party,
        status: "planned",
        created-at: current-time
      }
    )

    (var-set mitigation-counter mitigation-id)
    (ok mitigation-id)
  )
)

;; Approve assessment
(define-public (approve-assessment
  (assessment-id uint)
  (approved bool)
  (comments (string-ascii 300))
)
  (let
    (
      (assessment (unwrap! (map-get? impact-assessments { assessment-id: assessment-id }) ERR-ASSESSMENT-NOT-FOUND))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    ;; Only authorized agencies should approve (would check with core contract)

    (map-set assessment-approvals
      { assessment-id: assessment-id, approver: tx-sender }
      { approved: approved, approval-date: current-time, comments: comments }
    )

    ;; Update assessment status
    (map-set impact-assessments
      { assessment-id: assessment-id }
      (merge assessment {
        status: (if approved "approved" "rejected")
      })
    )
    (ok true)
  )
)

;; Update mitigation status
(define-public (update-mitigation-status (mitigation-id uint) (new-status (string-ascii 20)))
  (let
    (
      (mitigation (unwrap! (map-get? mitigation-measures { mitigation-id: mitigation-id }) ERR-ASSESSMENT-NOT-FOUND))
    )
    (asserts!
      (or
        (is-eq (get responsible-party mitigation) tx-sender)
        ;; Would check if user is authorized agency
        true
      )
      ERR-NOT-AUTHORIZED
    )
    (asserts!
      (or
        (is-eq new-status "planned")
        (is-eq new-status "in-progress")
        (is-eq new-status "completed")
        (is-eq new-status "delayed")
        (is-eq new-status "cancelled")
      )
      ERR-INVALID-INPUT
    )

    (map-set mitigation-measures
      { mitigation-id: mitigation-id }
      (merge mitigation { status: new-status })
    )
    (ok true)
  )
)

;; Verify baseline study
(define-public (verify-baseline-study (project-id uint) (category (string-ascii 50)))
  (let
    (
      (study (unwrap! (map-get? baseline-studies { project-id: project-id, category: category }) ERR-ASSESSMENT-NOT-FOUND))
    )
    ;; Only authorized agencies should verify

    (map-set baseline-studies
      { project-id: project-id, category: category }
      (merge study { verified: true })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get baseline study
(define-read-only (get-baseline-study (project-id uint) (category (string-ascii 50)))
  (map-get? baseline-studies { project-id: project-id, category: category })
)

;; Get impact assessment
(define-read-only (get-impact-assessment (assessment-id uint))
  (map-get? impact-assessments { assessment-id: assessment-id })
)

;; Get mitigation measure
(define-read-only (get-mitigation-measure (mitigation-id uint))
  (map-get? mitigation-measures { mitigation-id: mitigation-id })
)

;; Get assessment approval
(define-read-only (get-assessment-approval (assessment-id uint) (approver principal))
  (map-get? assessment-approvals { assessment-id: assessment-id, approver: approver })
)

;; Calculate risk score
(define-read-only (get-risk-score (severity uint) (probability uint))
  (calculate-risk-score severity probability)
)

;; Get assessment counter
(define-read-only (get-assessment-counter)
  (var-get assessment-counter)
)

;; Get mitigation counter
(define-read-only (get-mitigation-counter)
  (var-get mitigation-counter)
)
