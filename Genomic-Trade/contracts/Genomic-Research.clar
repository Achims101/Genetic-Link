;; GenomicDataExchange: Decentralized Genomic Research Data Marketplace
;; A blockchain-based platform enabling secure, privacy-preserving exchange of genomic datasets 
;; between data contributors and research institutions with built-in quality assurance, 
;; transparent pricing, reputation systems, and automated royalty distribution for advancing 
;; collaborative genomic research while protecting participant privacy and data ownership rights.

;; Platform configuration parameters
(define-constant platform-owner tx-sender)
(define-constant default-commission-rate u8)
(define-constant max-commission-rate u25)
(define-constant min-dataset-price-ustx u1000)

;; Data quality and validation limits
(define-constant min-quality-score u1)
(define-constant max-quality-score u5)
(define-constant max-dataset-id u99999999)

;; Content length constraints
(define-constant min-text-length u1)
(define-constant max-metadata-uri-length u512)
(define-constant max-category-length u100)
(define-constant max-access-level-length u30)
(define-constant max-tech-description-length u150)
(define-constant max-research-purpose-length u300)
(define-constant max-review-text-length u1000)

;; Error definitions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u200))
(define-constant ERR-DATASET-NOT-FOUND (err u201))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u202))
(define-constant ERR-PAYMENT-TOO-LOW (err u203))
(define-constant ERR-DATASET-ID-EXISTS (err u204))
(define-constant ERR-INVALID-PRICE (err u205))
(define-constant ERR-DATASET-UNAVAILABLE (err u206))
(define-constant ERR-ACCESS-ALREADY-GRANTED (err u207))
(define-constant ERR-INVALID-PARAMETERS (err u208))
(define-constant ERR-MARKETPLACE-SUSPENDED (err u209))
(define-constant ERR-INVALID-QUALITY-SCORE (err u210))
(define-constant ERR-REVIEW-NOT-AUTHORIZED (err u211))
(define-constant ERR-INVALID-DATASET-ID (err u212))
(define-constant ERR-TEXT-LENGTH-VIOLATION (err u213))
(define-constant ERR-INVALID-HASH-FORMAT (err u214))
(define-constant ERR-INVALID-WALLET-ADDRESS (err u215))

;; Platform state variables
(define-data-var marketplace-active bool true)
(define-data-var current-commission-rate uint default-commission-rate)
(define-data-var next-dataset-id uint u1000)
(define-data-var total-transactions uint u0)
(define-data-var total-commission-earned uint u0)

;; Core data structures
(define-map genomic-datasets
    { dataset-id: uint }
    {
        owner: principal,
        data-hash: (buff 32),
        metadata-uri: (string-ascii 512),
        price-ustx: uint,
        research-category: (string-ascii 100),
        access-tier: (string-ascii 30),
        is-available: bool,
        created-at-block: uint,
        purchase-count: uint,
        admin-verified: bool,
        sample-count: uint,
        sequencing-tech: (string-ascii 150)
    }
)

(define-map user-profiles
    { user-address: principal }
    {
        reputation-points: uint,
        datasets-contributed: uint,
        datasets-purchased: uint,
        is-verified: bool,
        joined-at-block: uint,
        total-earnings: uint,
        research-focus: (string-ascii 100),
        institution: (string-ascii 200)
    }
)

(define-map dataset-access-grants
    { dataset-id: uint, researcher: principal }
    {
        granted-at-block: uint,
        access-granted: bool,
        payment-amount: uint,
        expires-at-block: (optional uint),
        research-purpose: (string-ascii 300)
    }
)

(define-map dataset-reviews
    { dataset-id: uint, reviewer: principal }
    {
        quality-score: uint,
        review-text: (string-utf8 1000),
        reviewed-at-block: uint,
        reviewer-verified: bool,
        helpfulness-votes: uint
    }
)

(define-map dataset-analytics
    { dataset-id: uint }
    {
        total-revenue: uint,
        average-rating: uint,
        review-count: uint,
        last-activity-block: uint,
        popularity-score: uint
    }
)

;; Validation helper functions
(define-private (is-valid-dataset-id (id uint))
    (and (> id u0) (<= id max-dataset-id))
)

(define-private (is-valid-metadata-uri (uri (string-ascii 512)))
    (and (>= (len uri) min-text-length) (<= (len uri) max-metadata-uri-length))
)

(define-private (is-valid-category (category (string-ascii 100)))
    (and (>= (len category) min-text-length) (<= (len category) max-category-length))
)

(define-private (is-valid-access-level (level (string-ascii 30)))
    (and (>= (len level) min-text-length) (<= (len level) max-access-level-length))
)

(define-private (is-valid-tech-description (description (string-ascii 150)))
    (and (>= (len description) min-text-length) (<= (len description) max-tech-description-length))
)

(define-private (is-valid-research-purpose (purpose (string-ascii 300)))
    (and (>= (len purpose) min-text-length) (<= (len purpose) max-research-purpose-length))
)

(define-private (is-valid-review-text (text (string-utf8 1000)))
    (and (>= (len text) min-text-length) (<= (len text) max-review-text-length))
)

(define-private (is-valid-data-hash (hash (buff 32)))
    (is-eq (len hash) u32)
)

(define-private (is-valid-wallet-address (address principal))
    (and 
        (not (is-eq address 'SP000000000000000000002Q6VF78))
        (not (is-eq address tx-sender))
    )
)

;; Authorization and status checks
(define-private (is-platform-owner)
    (is-eq tx-sender platform-owner)
)

(define-private (is-marketplace-active)
    (var-get marketplace-active)
)

(define-private (is-valid-price (price uint))
    (>= price min-dataset-price-ustx)
)

(define-private (is-valid-quality-score (score uint))
    (and (>= score min-quality-score) (<= score max-quality-score))
)

(define-private (ensure-user-profile-exists (user principal))
    (match (map-get? user-profiles { user-address: user })
        existing-profile (ok true)
        (begin
            (map-set user-profiles
                { user-address: user }
                {
                    reputation-points: u750,
                    datasets-contributed: u0,
                    datasets-purchased: u0,
                    is-verified: false,
                    joined-at-block: block-height,
                    total-earnings: u0,
                    research-focus: "general-genomics",
                    institution: "independent-researcher"
                }
            )
            (ok true)
        )
    )
)

;; Dataset management functions
(define-public (register-genomic-dataset
    (data-fingerprint (buff 32))
    (metadata-location (string-ascii 512))
    (dataset-price uint)
    (category (string-ascii 100))
    (access-tier (string-ascii 30))
    (sample-size uint)
    (sequencing-technology (string-ascii 150))
    (research-purpose (string-ascii 300))
)
    (let (
        (new-dataset-id (var-get next-dataset-id))
        (commission-fee (/ (* dataset-price (var-get current-commission-rate)) u100))
    )
        (asserts! (is-marketplace-active) ERR-MARKETPLACE-SUSPENDED)
        (asserts! (is-valid-price dataset-price) ERR-INVALID-PRICE)
        (asserts! (is-valid-data-hash data-fingerprint) ERR-INVALID-HASH-FORMAT)
        (asserts! (is-valid-metadata-uri metadata-location) ERR-TEXT-LENGTH-VIOLATION)
        (asserts! (is-valid-category category) ERR-TEXT-LENGTH-VIOLATION)
        (asserts! (is-valid-access-level access-tier) ERR-TEXT-LENGTH-VIOLATION)
        (asserts! (is-valid-tech-description sequencing-technology) ERR-TEXT-LENGTH-VIOLATION)
        (asserts! (is-valid-research-purpose research-purpose) ERR-TEXT-LENGTH-VIOLATION)
        (asserts! (> sample-size u0) ERR-INVALID-PARAMETERS)
        
        (unwrap-panic (ensure-user-profile-exists tx-sender))
        
        (map-set genomic-datasets
            { dataset-id: new-dataset-id }
            {
                owner: tx-sender,
                data-hash: data-fingerprint,
                metadata-uri: metadata-location,
                price-ustx: dataset-price,
                research-category: category,
                access-tier: access-tier,
                is-available: true,
                created-at-block: block-height,
                purchase-count: u0,
                admin-verified: false,
                sample-count: sample-size,
                sequencing-tech: sequencing-technology
            }
        )
        
        (map-set dataset-analytics
            { dataset-id: new-dataset-id }
            {
                total-revenue: u0,
                average-rating: u0,
                review-count: u0,
                last-activity-block: u0,
                popularity-score: u100
            }
        )
        
        (match (map-get? user-profiles { user-address: tx-sender })
            user-data
            (map-set user-profiles
                { user-address: tx-sender }
                (merge user-data { 
                    datasets-contributed: (+ (get datasets-contributed user-data) u1) 
                })
            )
            false
        )
        
        (var-set next-dataset-id (+ new-dataset-id u1))
        (ok new-dataset-id)
    )
)

(define-public (update-dataset-price 
    (dataset-id uint) 
    (new-price uint)
)
    (let (
        (dataset-info (unwrap! (map-get? genomic-datasets { dataset-id: dataset-id }) ERR-DATASET-NOT-FOUND))
    )
        (asserts! (is-marketplace-active) ERR-MARKETPLACE-SUSPENDED)
        (asserts! (is-valid-dataset-id dataset-id) ERR-INVALID-DATASET-ID)
        (asserts! (is-eq tx-sender (get owner dataset-info)) ERR-INSUFFICIENT-PERMISSIONS)
        (asserts! (is-valid-price new-price) ERR-INVALID-PRICE)
        
        (map-set genomic-datasets
            { dataset-id: dataset-id }
            (merge dataset-info { price-ustx: new-price })
        )
        (ok true)
    )
)

(define-public (toggle-dataset-availability (dataset-id uint))
    (let (
        (dataset-info (unwrap! (map-get? genomic-datasets { dataset-id: dataset-id }) ERR-DATASET-NOT-FOUND))
    )
        (asserts! (is-valid-dataset-id dataset-id) ERR-INVALID-DATASET-ID)
        (asserts! (is-eq tx-sender (get owner dataset-info)) ERR-INSUFFICIENT-PERMISSIONS)
        
        (map-set genomic-datasets
            { dataset-id: dataset-id }
            (merge dataset-info { 
                is-available: (not (get is-available dataset-info)) 
            })
        )
        (ok true)
    )
)

;; Data access and purchase functions
(define-public (purchase-dataset-access 
    (dataset-id uint)
    (research-purpose (string-ascii 300))
)
    (let (
        (dataset-info (unwrap! (map-get? genomic-datasets { dataset-id: dataset-id }) ERR-DATASET-NOT-FOUND))
        (access-cost (get price-ustx dataset-info))
        (commission-amount (/ (* access-cost (var-get current-commission-rate)) u100))
        (owner-payment (- access-cost commission-amount))
        (dataset-owner (get owner dataset-info))
    )
        (asserts! (is-marketplace-active) ERR-MARKETPLACE-SUSPENDED)
        (asserts! (is-valid-dataset-id dataset-id) ERR-INVALID-DATASET-ID)
        (asserts! (is-valid-research-purpose research-purpose) ERR-TEXT-LENGTH-VIOLATION)
        (asserts! (get is-available dataset-info) ERR-DATASET-UNAVAILABLE)
        (asserts! (not (is-eq tx-sender dataset-owner)) ERR-INSUFFICIENT-PERMISSIONS)
        
        (asserts! (is-none (map-get? dataset-access-grants 
                         { dataset-id: dataset-id, researcher: tx-sender })) 
                 ERR-ACCESS-ALREADY-GRANTED)
        
        (unwrap-panic (ensure-user-profile-exists tx-sender))
        
        (try! (stx-transfer? owner-payment tx-sender dataset-owner))
        (try! (stx-transfer? commission-amount tx-sender platform-owner))
        
        (map-set dataset-access-grants
            { dataset-id: dataset-id, researcher: tx-sender }
            {
                granted-at-block: block-height,
                access-granted: true,
                payment-amount: access-cost,
                expires-at-block: none,
                research-purpose: research-purpose
            }
        )
        
        (map-set genomic-datasets
            { dataset-id: dataset-id }
            (merge dataset-info { 
                purchase-count: (+ (get purchase-count dataset-info) u1) 
            })
        )
        
        (match (map-get? user-profiles { user-address: dataset-owner })
            owner-data
            (map-set user-profiles
                { user-address: dataset-owner }
                (merge owner-data { 
                    total-earnings: (+ (get total-earnings owner-data) owner-payment) 
                })
            )
            false
        )
        
        (match (map-get? user-profiles { user-address: tx-sender })
            buyer-data
            (map-set user-profiles
                { user-address: tx-sender }
                (merge buyer-data { 
                    datasets-purchased: (+ (get datasets-purchased buyer-data) u1) 
                })
            )
            false
        )
        
        (var-set total-transactions (+ (var-get total-transactions) u1))
        (var-set total-commission-earned (+ (var-get total-commission-earned) commission-amount))
        
        (match (map-get? dataset-analytics { dataset-id: dataset-id })
            analytics-data
            (map-set dataset-analytics
                { dataset-id: dataset-id }
                (merge analytics-data {
                    total-revenue: (+ (get total-revenue analytics-data) access-cost),
                    last-activity-block: block-height,
                    popularity-score: (+ (get popularity-score analytics-data) u10)
                })
            )
            false
        )
        
        (ok true)
    )
)

;; Quality evaluation system
(define-public (submit-dataset-review
    (dataset-id uint)
    (quality-rating uint)
    (review-content (string-utf8 1000))
)
    (let (
        (reviewer-profile (unwrap! (map-get? user-profiles { user-address: tx-sender }) ERR-INSUFFICIENT-PERMISSIONS))
    )
        (asserts! (is-marketplace-active) ERR-MARKETPLACE-SUSPENDED)
        (asserts! (is-valid-dataset-id dataset-id) ERR-INVALID-DATASET-ID)
        (asserts! (is-valid-quality-score quality-rating) ERR-INVALID-QUALITY-SCORE)
        (asserts! (is-valid-review-text review-content) ERR-TEXT-LENGTH-VIOLATION)
        
        (asserts! (is-some (map-get? dataset-access-grants 
                          { dataset-id: dataset-id, researcher: tx-sender }))
                 ERR-REVIEW-NOT-AUTHORIZED)
        
        (asserts! (is-some (map-get? genomic-datasets { dataset-id: dataset-id })) 
                 ERR-DATASET-NOT-FOUND)
        
        (map-set dataset-reviews
            { dataset-id: dataset-id, reviewer: tx-sender }
            {
                quality-score: quality-rating,
                review-text: review-content,
                reviewed-at-block: block-height,
                reviewer-verified: (get is-verified reviewer-profile),
                helpfulness-votes: u0
            }
        )
        
        (match (map-get? dataset-analytics { dataset-id: dataset-id })
            current-analytics
            (let (
                (new-review-count (+ (get review-count current-analytics) u1))
                (current-avg (get average-rating current-analytics))
                (new-average (/ (+ (* current-avg (get review-count current-analytics)) quality-rating) new-review-count))
            )
                (map-set dataset-analytics
                    { dataset-id: dataset-id }
                    (merge current-analytics {
                        average-rating: new-average,
                        review-count: new-review-count
                    })
                )
            )
            false
        )
        
        (ok true)
    )
)

;; Administrative functions
(define-public (verify-user-institution (user-address principal))
    (let (
        (user-data (unwrap! (map-get? user-profiles { user-address: user-address }) ERR-DATASET-NOT-FOUND))
    )
        (asserts! (is-platform-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-wallet-address user-address) ERR-INVALID-WALLET-ADDRESS)
        
        (map-set user-profiles
            { user-address: user-address }
            (merge user-data { is-verified: true })
        )
        (ok true)
    )
)

(define-public (set-commission-rate (new-rate uint))
    (begin
        (asserts! (is-platform-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-rate max-commission-rate) ERR-INVALID-PARAMETERS)
        
        (var-set current-commission-rate new-rate)
        (ok true)
    )
)

(define-public (toggle-marketplace-status)
    (begin
        (asserts! (is-platform-owner) ERR-UNAUTHORIZED-ACCESS)
        (var-set marketplace-active (not (var-get marketplace-active)))
        (ok true)
    )
)

(define-public (verify-dataset-quality (dataset-id uint))
    (let (
        (dataset-info (unwrap! (map-get? genomic-datasets { dataset-id: dataset-id }) ERR-DATASET-NOT-FOUND))
    )
        (asserts! (is-platform-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-dataset-id dataset-id) ERR-INVALID-DATASET-ID)
        
        (map-set genomic-datasets
            { dataset-id: dataset-id }
            (merge dataset-info { admin-verified: true })
        )
        (ok true)
    )
)

;; Query functions
(define-read-only (get-dataset-info (dataset-id uint))
    (map-get? genomic-datasets { dataset-id: dataset-id })
)

(define-read-only (get-user-profile (user-address principal))
    (map-get? user-profiles { user-address: user-address })
)

(define-read-only (has-dataset-access (dataset-id uint) (researcher principal))
    (is-some (map-get? dataset-access-grants { dataset-id: dataset-id, researcher: researcher }))
)

(define-read-only (get-access-details (dataset-id uint) (researcher principal))
    (map-get? dataset-access-grants { dataset-id: dataset-id, researcher: researcher })
)

(define-read-only (get-dataset-review (dataset-id uint) (reviewer principal))
    (map-get? dataset-reviews { dataset-id: dataset-id, reviewer: reviewer })
)

(define-read-only (get-dataset-analytics (dataset-id uint))
    (map-get? dataset-analytics { dataset-id: dataset-id })
)

(define-read-only (get-commission-rate)
    (var-get current-commission-rate)
)

(define-read-only (get-next-dataset-id)
    (var-get next-dataset-id)
)

(define-read-only (is-marketplace-operational)
    (var-get marketplace-active)
)

(define-read-only (get-platform-owner)
    platform-owner
)

(define-read-only (get-platform-stats)
    {
        total-transactions: (var-get total-transactions),
        total-commission-earned: (var-get total-commission-earned),
        current-commission-rate: (var-get current-commission-rate),
        next-dataset-id: (var-get next-dataset-id),
        marketplace-active: (var-get marketplace-active)
    }
)