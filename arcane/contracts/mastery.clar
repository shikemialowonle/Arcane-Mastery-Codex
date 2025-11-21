;; Arcane Mastery Codex Smart Contract
;; A platform for inscribing, collecting, and verifying mastery sigils

;; Constants
(define-constant codex-keeper tx-sender)
(define-constant err-keeper-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-not-scribe (err u106))
(define-constant err-sigil-sealed (err u107))
(define-constant err-invalid-principal (err u108))

;; Data Variables
(define-data-var next-sigil-id uint u1)
(define-data-var next-tome-id uint u1)

;; Data Maps
(define-map sigils
    uint
    {
        title: (string-ascii 50),
        lore: (string-ascii 200),
        scribe: principal,
        arcanum: (string-ascii 30),
        total-inscribed: uint,
        empowered: bool,
        forged-at: uint
    }
)

(define-map adept-sigils
    {adept: principal, sigil-id: uint}
    {
        inscribed-at: uint,
        scribe: principal,
        proof-rune: (string-ascii 100),
        nullified: bool,
        tome-id: uint
    }
)

(define-map sigil-scribes
    principal
    {
        alias: (string-ascii 50),
        sanctioned: bool,
        total-inscribed: uint,
        initiated-at: uint
    }
)

(define-map adept-tomes
    {adept: principal, tome-id: uint}
    {
        title: (string-ascii 50),
        chronicle: (string-ascii 150),
        sigil-count: uint,
        bound-at: uint
    }
)

(define-map tome-sigils
    {tome-id: uint, sigil-id: uint}
    bool
)

(define-map adept-chronicle
    principal
    {
        total-sigils: uint,
        total-tomes: uint,
        essence-score: uint
    }
)

;; Private functions for validation
(define-private (is-valid-principal (address principal))
    (not (is-eq address codex-keeper))
)

(define-private (is-valid-string (input (string-ascii 200)))
    (and (> (len input) u0) (<= (len input) u200))
)

(define-private (is-valid-short-string (input (string-ascii 50)))
    (and (> (len input) u0) (<= (len input) u50))
)

(define-private (is-valid-arcanum (input (string-ascii 30)))
    (and (> (len input) u0) (<= (len input) u30))
)

(define-private (is-valid-rune (input (string-ascii 100)))
    (and (>= (len input) u0) (<= (len input) u100))
)

(define-private (is-valid-chronicle (input (string-ascii 150)))
    (and (> (len input) u0) (<= (len input) u150))
)

;; Read-only functions
(define-read-only (get-sigil (sigil-id uint))
    (map-get? sigils sigil-id)
)

(define-read-only (get-adept-sigil (adept principal) (sigil-id uint))
    (map-get? adept-sigils {adept: adept, sigil-id: sigil-id})
)

(define-read-only (get-scribe-info (scribe principal))
    (map-get? sigil-scribes scribe)
)

(define-read-only (get-adept-chronicle (adept principal))
    (default-to 
        {total-sigils: u0, total-tomes: u0, essence-score: u0}
        (map-get? adept-chronicle adept)
    )
)

(define-read-only (bears-sigil (adept principal) (sigil-id uint))
    (match (map-get? adept-sigils {adept: adept, sigil-id: sigil-id})
        sigil-data (not (get nullified sigil-data))
        false
    )
)

(define-read-only (get-adept-tome (adept principal) (tome-id uint))
    (map-get? adept-tomes {adept: adept, tome-id: tome-id})
)

(define-read-only (is-sigil-in-tome (tome-id uint) (sigil-id uint))
    (default-to false (map-get? tome-sigils {tome-id: tome-id, sigil-id: sigil-id}))
)

(define-read-only (get-next-sigil-id)
    (var-get next-sigil-id)
)

;; Public functions
(define-public (initiate-scribe (alias (string-ascii 50)))
    (let ((scribe tx-sender))
        (asserts! (is-valid-short-string alias) err-invalid-input)
        (asserts! (is-none (map-get? sigil-scribes scribe)) err-already-exists)
        (ok (map-set sigil-scribes scribe
            {
                alias: alias,
                sanctioned: false,
                total-inscribed: u0,
                initiated-at: block-height
            }
        ))
    )
)

(define-public (forge-sigil 
    (title (string-ascii 50))
    (lore (string-ascii 200))
    (arcanum (string-ascii 30)))
    (let 
        (
            (sigil-id (var-get next-sigil-id))
            (scribe tx-sender)
        )
        (asserts! (is-valid-short-string title) err-invalid-input)
        (asserts! (is-valid-string lore) err-invalid-input)
        (asserts! (is-valid-arcanum arcanum) err-invalid-input)
        (asserts! (is-some (map-get? sigil-scribes scribe)) err-unauthorized)
        (map-set sigils sigil-id
            {
                title: title,
                lore: lore,
                scribe: scribe,
                arcanum: arcanum,
                total-inscribed: u0,
                empowered: true,
                forged-at: block-height
            }
        )
        (var-set next-sigil-id (+ sigil-id u1))
        (ok sigil-id)
    )
)

(define-public (inscribe-sigil 
    (recipient principal)
    (sigil-id uint)
    (proof-rune (string-ascii 100)))
    (let
        (
            (sigil-data (unwrap! (map-get? sigils sigil-id) err-not-found))
            (scribe tx-sender)
            (validated-recipient recipient)
        )
        (asserts! (not (is-eq validated-recipient scribe)) err-invalid-principal)
        (asserts! (is-valid-rune proof-rune) err-invalid-input)
        (asserts! (is-eq scribe (get scribe sigil-data)) err-not-scribe)
        (asserts! (get empowered sigil-data) err-sigil-sealed)
        (asserts! (is-none (map-get? adept-sigils {adept: validated-recipient, sigil-id: sigil-id})) err-already-claimed)
        
        (map-set adept-sigils {adept: validated-recipient, sigil-id: sigil-id}
            {
                inscribed-at: block-height,
                scribe: scribe,
                proof-rune: proof-rune,
                nullified: false,
                tome-id: u0
            }
        )
        
        (map-set sigils sigil-id (merge sigil-data {total-inscribed: (+ (get total-inscribed sigil-data) u1)}))
        
        (match (map-get? sigil-scribes scribe)
            scribe-info (map-set sigil-scribes scribe 
                (merge scribe-info {total-inscribed: (+ (get total-inscribed scribe-info) u1)}))
            false
        )
        
        (let ((chronicle (get-adept-chronicle validated-recipient)))
            (map-set adept-chronicle validated-recipient
                (merge chronicle {
                    total-sigils: (+ (get total-sigils chronicle) u1),
                    essence-score: (+ (get essence-score chronicle) u10)
                })
            )
        )
        (ok true)
    )
)

(define-public (nullify-sigil (adept principal) (sigil-id uint))
    (let
        (
            (sigil-data (unwrap! (map-get? sigils sigil-id) err-not-found))
            (validated-adept adept)
            (adept-sigil (unwrap! (map-get? adept-sigils {adept: validated-adept, sigil-id: sigil-id}) err-not-found))
        )
        (asserts! (not (is-eq validated-adept tx-sender)) err-invalid-principal)
        (asserts! (is-eq tx-sender (get scribe sigil-data)) err-not-scribe)
        (asserts! (not (get nullified adept-sigil)) err-sigil-sealed)
        
        (map-set adept-sigils {adept: validated-adept, sigil-id: sigil-id}
            (merge adept-sigil {nullified: true})
        )
        (ok true)
    )
)

(define-public (bind-tome (title (string-ascii 50)) (chronicle (string-ascii 150)))
    (let
        (
            (tome-id (var-get next-tome-id))
            (adept tx-sender)
        )
        (asserts! (is-valid-short-string title) err-invalid-input)
        (asserts! (is-valid-chronicle chronicle) err-invalid-input)
        (map-set adept-tomes {adept: adept, tome-id: tome-id}
            {
                title: title,
                chronicle: chronicle,
                sigil-count: u0,
                bound-at: block-height
            }
        )
        (var-set next-tome-id (+ tome-id u1))
        
        (let ((adept-stats (get-adept-chronicle adept)))
            (map-set adept-chronicle adept
                (merge adept-stats {total-tomes: (+ (get total-tomes adept-stats) u1)})
            )
        )
        (ok tome-id)
    )
)

(define-public (enshrine-sigil-in-tome (tome-id uint) (sigil-id uint))
    (let
        (
            (adept tx-sender)
            (tome (unwrap! (map-get? adept-tomes {adept: adept, tome-id: tome-id}) err-not-found))
        )
        (asserts! (bears-sigil adept sigil-id) err-not-found)
        (asserts! (not (is-sigil-in-tome tome-id sigil-id)) err-already-exists)
        
        (map-set tome-sigils {tome-id: tome-id, sigil-id: sigil-id} true)
        (map-set adept-tomes {adept: adept, tome-id: tome-id}
            (merge tome {sigil-count: (+ (get sigil-count tome) u1)})
        )
        
        (match (map-get? adept-sigils {adept: adept, sigil-id: sigil-id})
            adept-sigil (map-set adept-sigils {adept: adept, sigil-id: sigil-id}
                (merge adept-sigil {tome-id: tome-id}))
            false
        )
        (ok true)
    )
)

(define-public (sanction-scribe (scribe principal))
    (let ((validated-scribe scribe))
        (asserts! (is-eq tx-sender codex-keeper) err-keeper-only)
        (asserts! (not (is-eq validated-scribe codex-keeper)) err-invalid-principal)
        (match (map-get? sigil-scribes validated-scribe)
            scribe-info (ok (map-set sigil-scribes validated-scribe (merge scribe-info {sanctioned: true})))
            err-not-found
        )
    )
)

(define-public (seal-sigil (sigil-id uint))
    (let ((sigil-data (unwrap! (map-get? sigils sigil-id) err-not-found)))
        (asserts! (is-eq tx-sender (get scribe sigil-data)) err-not-scribe)
        (ok (map-set sigils sigil-id (merge sigil-data {empowered: false})))
    )
)

(define-public (empower-sigil (sigil-id uint))
    (let ((sigil-data (unwrap! (map-get? sigils sigil-id) err-not-found)))
        (asserts! (is-eq tx-sender (get scribe sigil-data)) err-not-scribe)
        (ok (map-set sigils sigil-id (merge sigil-data {empowered: true})))
    )
)