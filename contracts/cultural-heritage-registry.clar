;; title: cultural-heritage-registry
;; version:
;; summary:
;; description:
;; Cultural Heritage Registry Smart Contract
;; A blockchain system for protecting, verifying, and tokenizing cultural artifacts, crafts, and historical documents

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ARTIFACT-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VERIFIED (err u102))
(define-constant ERR-NOT-VERIFIER (err u103))
(define-constant ERR-INVALID-VERIFICATION-STATUS (err u104))
(define-constant ERR-NOT-ARTIFACT-OWNER (err u105))
(define-constant ERR-TRANSFER-NOT-ALLOWED (err u106))
(define-constant ERR-VERIFIER-ALREADY-EXISTS (err u107))
(define-constant ERR-VERIFIER-NOT-FOUND (err u108))
(define-constant ERR-INVALID-ARTIFACT-ID (err u109))
(define-constant ERR-EMPTY-STRING (err u110))
(define-constant ERR-ALREADY-DISPUTED (err u111))
(define-constant ERR-CANNOT-TRANSFER-TO-SELF (err u112))

(define-constant STATUS-PENDING "pending")
(define-constant STATUS-VERIFIED "verified")
(define-constant STATUS-DISPUTED "disputed")
(define-constant STATUS-REVOKED "revoked")

;; Data Variables
(define-data-var artifact-counter uint u0)
(define-data-var contract-owner principal CONTRACT-OWNER)

;; Data Maps

;; Main artifact registry
(define-map artifacts
  { artifact-id: uint }
  {
    name: (string-utf8 100),
    description: (string-utf8 500),
    origin: (string-utf8 100),
    era: (string-utf8 50),
    category: (string-utf8 50),
    owner: principal,
    registrar: principal,
    registered-at: uint,
    verification-status: (string-ascii 20),
    verifier: (optional principal),
    verified-at: (optional uint)
  }
)

;; Authorized verifiers
(define-map verifiers
  { verifier: principal }
  { authorized: bool, authorized-at: uint }
)

;; Provenance tracking - transfer history
(define-map provenance
  { artifact-id: uint, transfer-index: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transferred-at: uint
  }
)

;; Track number of transfers per artifact
(define-map transfer-count
  { artifact-id: uint }
  { count: uint }
)

;; Owner's artifact list
(define-map owner-artifacts
  { owner: principal, artifact-id: uint }
  { owned: bool }
)

;; Dispute records
(define-map disputes
  { artifact-id: uint, dispute-index: uint }
  {
    disputer: principal,
    reason: (string-utf8 300),
    disputed-at: uint
  }
)

(define-map dispute-count
  { artifact-id: uint }
  { count: uint }
)

;; Private Functions

(define-private (is-contract-owner (caller principal))
  (is-eq caller (var-get contract-owner))
)

(define-private (is-authorized-verifier (caller principal))
  (default-to false
    (get authorized (map-get? verifiers { verifier: caller }))
  )
)

(define-private (validate-string (str (string-utf8 500)))
  (> (len str) u0)
)

(define-private (increment-artifact-counter)
  (let ((current-count (var-get artifact-counter)))
    (var-set artifact-counter (+ current-count u1))
    current-count
  )
)

(define-private (get-transfer-count-for-artifact (artifact-id uint))
  (default-to u0
    (get count (map-get? transfer-count { artifact-id: artifact-id }))
  )
)

(define-private (increment-transfer-count (artifact-id uint))
  (let ((current-count (get-transfer-count-for-artifact artifact-id)))
    (map-set transfer-count
      { artifact-id: artifact-id }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (get-dispute-count-for-artifact (artifact-id uint))
  (default-to u0
    (get count (map-get? dispute-count { artifact-id: artifact-id }))
  )
)

(define-private (increment-dispute-count (artifact-id uint))
  (let ((current-count (get-dispute-count-for-artifact artifact-id)))
    (map-set dispute-count
      { artifact-id: artifact-id }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (record-provenance (artifact-id uint) (previous-owner principal) (new-owner principal))
  (let ((transfer-index (increment-transfer-count artifact-id)))
    (map-set provenance
      { artifact-id: artifact-id, transfer-index: transfer-index }
      {
        previous-owner: previous-owner,
        new-owner: new-owner,
        transferred-at: burn-block-height
      }
    )
    true
  )
)

(define-private (update-owner-artifact-mapping (old-owner principal) (new-owner principal) (artifact-id uint))
  (begin
    (map-set owner-artifacts
      { owner: old-owner, artifact-id: artifact-id }
      { owned: false }
    )
    (map-set owner-artifacts
      { owner: new-owner, artifact-id: artifact-id }
      { owned: true }
    )
    true
  )
)

;; Public Functions

;; Register a new cultural heritage artifact
(define-public (register-artifact
    (name (string-utf8 100))
    (description (string-utf8 500))
    (origin (string-utf8 100))
    (era (string-utf8 50))
    (category (string-utf8 50))
  )
  (let
    (
      (artifact-id (+ (var-get artifact-counter) u1))
      (registrar tx-sender)
    )
    (asserts! (validate-string name) ERR-EMPTY-STRING)
    (asserts! (validate-string description) ERR-EMPTY-STRING)
    (asserts! (validate-string origin) ERR-EMPTY-STRING)
    (asserts! (validate-string era) ERR-EMPTY-STRING)
    (asserts! (validate-string category) ERR-EMPTY-STRING)
    
    (map-set artifacts
      { artifact-id: artifact-id }
      {
        name: name,
        description: description,
        origin: origin,
        era: era,
        category: category,
        owner: registrar,
        registrar: registrar,
        registered-at: burn-block-height,
        verification-status: STATUS-PENDING,
        verifier: none,
        verified-at: none
      }
    )
    
    (map-set owner-artifacts
      { owner: registrar, artifact-id: artifact-id }
      { owned: true }
    )
    
    (increment-artifact-counter)
    (ok artifact-id)
  )
)

;; Verify an artifact (only authorized verifiers)
(define-public (verify-artifact (artifact-id uint))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-status (get verification-status artifact))
    )
    (asserts! (is-authorized-verifier tx-sender) ERR-NOT-VERIFIER)
    (asserts! (or (is-eq current-status STATUS-PENDING) (is-eq current-status STATUS-DISPUTED)) ERR-ALREADY-VERIFIED)
    
    (map-set artifacts
      { artifact-id: artifact-id }
      (merge artifact {
        verification-status: STATUS-VERIFIED,
        verifier: (some tx-sender),
        verified-at: (some burn-block-height)
      })
    )
    (ok true)
  )
)

;; Dispute an artifact's authenticity
(define-public (dispute-artifact (artifact-id uint) (reason (string-utf8 300)))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-status (get verification-status artifact))
      (dispute-index (increment-dispute-count artifact-id))
    )
    (asserts! (validate-string reason) ERR-EMPTY-STRING)
    (asserts! (not (is-eq current-status STATUS-DISPUTED)) ERR-ALREADY-DISPUTED)
    
    (map-set artifacts
      { artifact-id: artifact-id }
      (merge artifact { verification-status: STATUS-DISPUTED })
    )
    
    (map-set disputes
      { artifact-id: artifact-id, dispute-index: dispute-index }
      {
        disputer: tx-sender,
        reason: reason,
        disputed-at: burn-block-height
      }
    )
    (ok true)
  )
)

;; Transfer artifact ownership
(define-public (transfer-artifact (artifact-id uint) (new-owner principal))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-owner (get owner artifact))
      (status (get verification-status artifact))
    )
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-ARTIFACT-OWNER)
    (asserts! (not (is-eq tx-sender new-owner)) ERR-CANNOT-TRANSFER-TO-SELF)
    (asserts! (or (is-eq status STATUS-VERIFIED) (is-eq status STATUS-PENDING)) ERR-TRANSFER-NOT-ALLOWED)
    
    (map-set artifacts
      { artifact-id: artifact-id }
      (merge artifact { owner: new-owner })
    )
    
    (record-provenance artifact-id current-owner new-owner)
    (update-owner-artifact-mapping current-owner new-owner artifact-id)
    (ok true)
  )
)

;; Update artifact metadata (owner only)
(define-public (update-artifact-metadata
    (artifact-id uint)
    (name (string-utf8 100))
    (description (string-utf8 500))
    (origin (string-utf8 100))
    (era (string-utf8 50))
    (category (string-utf8 50))
  )
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
      (current-owner (get owner artifact))
    )
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-ARTIFACT-OWNER)
    (asserts! (validate-string name) ERR-EMPTY-STRING)
    (asserts! (validate-string description) ERR-EMPTY-STRING)
    (asserts! (validate-string origin) ERR-EMPTY-STRING)
    (asserts! (validate-string era) ERR-EMPTY-STRING)
    (asserts! (validate-string category) ERR-EMPTY-STRING)
    
    (map-set artifacts
      { artifact-id: artifact-id }
      (merge artifact {
        name: name,
        description: description,
        origin: origin,
        era: era,
        category: category
      })
    )
    (ok true)
  )
)

;; Add authorized verifier (contract owner only)
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? verifiers { verifier: verifier })) ERR-VERIFIER-ALREADY-EXISTS)
    
    (map-set verifiers
      { verifier: verifier }
      { authorized: true, authorized-at: burn-block-height }
    )
    (ok true)
  )
)

;; Remove verifier authorization (contract owner only)
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? verifiers { verifier: verifier })) ERR-VERIFIER-NOT-FOUND)
    
    (map-delete verifiers { verifier: verifier })
    (ok true)
  )
)

;; Revoke artifact verification (contract owner only)
(define-public (revoke-verification (artifact-id uint))
  (let
    (
      (artifact (unwrap! (map-get? artifacts { artifact-id: artifact-id }) ERR-ARTIFACT-NOT-FOUND))
    )
    (asserts! (is-contract-owner tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set artifacts
      { artifact-id: artifact-id }
      (merge artifact {
        verification-status: STATUS-REVOKED,
        verifier: none,
        verified-at: none
      })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get complete artifact details
(define-read-only (get-artifact (artifact-id uint))
  (map-get? artifacts { artifact-id: artifact-id })
)

;; Get artifact owner
(define-read-only (get-artifact-owner (artifact-id uint))
  (match (map-get? artifacts { artifact-id: artifact-id })
    artifact (ok (get owner artifact))
    ERR-ARTIFACT-NOT-FOUND
  )
)

;; Get artifact verification status
(define-read-only (get-artifact-verification-status (artifact-id uint))
  (match (map-get? artifacts { artifact-id: artifact-id })
    artifact (ok (get verification-status artifact))
    ERR-ARTIFACT-NOT-FOUND
  )
)

;; Check if address is authorized verifier
(define-read-only (is-verifier (verifier principal))
  (is-authorized-verifier verifier)
)

;; Get provenance record for specific transfer
(define-read-only (get-provenance-record (artifact-id uint) (transfer-index uint))
  (map-get? provenance { artifact-id: artifact-id, transfer-index: transfer-index })
)

;; Get total number of registered artifacts
(define-read-only (get-total-artifacts)
  (ok (var-get artifact-counter))
)

;; Check if owner has specific artifact
(define-read-only (does-owner-have-artifact (owner principal) (artifact-id uint))
  (default-to false
    (get owned (map-get? owner-artifacts { owner: owner, artifact-id: artifact-id }))
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

;; Get total transfers for artifact
(define-read-only (get-artifact-transfer-count (artifact-id uint))
  (ok (get-transfer-count-for-artifact artifact-id))
)

;; Get dispute record
(define-read-only (get-dispute-record (artifact-id uint) (dispute-index uint))
  (map-get? disputes { artifact-id: artifact-id, dispute-index: dispute-index })
)

;; Get total disputes for artifact
(define-read-only (get-artifact-dispute-count (artifact-id uint))
  (ok (get-dispute-count-for-artifact artifact-id))
)

;; Get verifier details
(define-read-only (get-verifier-info (verifier principal))
  (map-get? verifiers { verifier: verifier })
)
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

