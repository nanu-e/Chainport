;; Define SIP-009 NFT Trait
(define-trait digital-asset-trait
    (
        ;; Transfer token to a specified principal
        (transfer (uint principal principal) (response bool uint))

        ;; Get the owner of the specified token ID
        (get-owner (uint) (response (optional principal) uint))

        ;; Get the last token ID
        (get-last-token-id () (response uint uint))

        ;; Get the token URI
        (get-token-uri (uint) (response (optional (string-utf8 256)) uint))
    )
)

;; Constants
(define-constant protocol-admin tx-sender)
(define-constant error-admin-only (err u100))
(define-constant error-not-token-owner (err u101))
(define-constant error-token-not-found (err u102))
(define-constant error-listing-not-found (err u103))
(define-constant error-insufficient-balance (err u104))
(define-constant error-invalid-amount (err u105))
(define-constant error-market-paused (err u106))

;; Data Variables
(define-data-var next-token-id uint u0)
(define-data-var market-paused bool false)
(define-data-var market-commission uint u250) ;; 2.5% fee (basis points)

;; Define the NFT
(define-non-fungible-token nft-collection uint)

;; Data Maps
(define-map token-registry
    uint 
    {
        token-owner: principal,
        token-uri: (string-utf8 256),
        minter: principal
    }
)

(define-map marketplace-listings
    uint 
    {
        sale-price: uint,
        seller: principal,
        expiry-block: uint
    }
)

;; Private Functions
(define-private (is-token-owner (token-id uint))
    (match (map-get? token-registry token-id)
        token-data (is-eq tx-sender (get token-owner token-data))
        false
    )    
)

(define-private (transfer-token (token-id uint) (from principal) (to principal))
    (let (
        (token-data (map-get? token-registry token-id))
    )
        (asserts! (is-some token-data) error-token-not-found)
        (try! (nft-transfer? nft-collection token-id from to))
        (map-set token-registry token-id 
            (merge (unwrap-panic token-data)
                   {token-owner: to}))
        (ok true)
    )
)

(define-private (compute-commission (sale-price uint))
    (/ (* sale-price (var-get market-commission)) u10000)
)

;; Public Functions

;; SIP009: Transfer token
(define-public (transfer (token-id uint) (from principal) (to principal))
    (begin
        (asserts! (not (var-get market-paused)) error-market-paused)
        (asserts! (is-eq tx-sender from) error-not-token-owner)
        (asserts! (is-token-owner token-id) error-not-token-owner)
        ;; Ensure the recipient is not the contract owner (optional safety check)
        (asserts! (not (is-eq to protocol-admin)) (err u999)) ;; Custom error for invalid recipient
        (transfer-token token-id from to)
    )
)

;; NFT Core Functions
(define-public (mint (token-uri (string-utf8 256)))
    (let
        ((token-id (+ (var-get next-token-id) u1)))
        (asserts! (not (var-get market-paused)) error-market-paused)
        ;; Ensure metadata-url is not empty
        (asserts! (> (len token-uri) u0) (err u998)) ;; Add custom error for empty metadata-url
        (try! (nft-mint? nft-collection token-id tx-sender))
        (map-set token-registry token-id 
            {
                token-owner: tx-sender,
                token-uri: token-uri,
                minter: tx-sender
            })
        (var-set next-token-id token-id)
        (ok token-id))
)

;; Marketplace Functions
(define-public (list-asset (token-id uint) (sale-price uint) (expiry-duration uint))
    (begin
        (asserts! (not (var-get market-paused)) error-market-paused)
        (asserts! (> sale-price u0) error-invalid-amount)
        (asserts! (is-token-owner token-id) error-not-token-owner)
        ;; Ensure expiry is a future block height
        (asserts! (> expiry-duration u0) (err u997)) ;; Add custom error for invalid expiry
        (map-set marketplace-listings token-id 
            {
                sale-price: sale-price,
                seller: tx-sender,
                expiry-block: (+ block-height expiry-duration)
            })
        (ok true))
)

(define-public (unlist-asset (token-id uint))
    (begin
        (asserts! (not (var-get market-paused)) error-market-paused)
        (asserts! (is-token-owner token-id) error-not-token-owner)
        (map-delete marketplace-listings token-id)
        (ok true))
)

(define-public (purchase-asset (token-id uint))
    (let
        (
            (listing (unwrap! (map-get? marketplace-listings token-id) error-listing-not-found))
            (sale-price (get sale-price listing))
            (seller (get seller listing))
            (expiry-block (get expiry-block listing))
        )
        (asserts! (not (var-get market-paused)) error-market-paused)
        (asserts! (<= block-height expiry-block) error-listing-not-found)
        (asserts! (>= (stx-get-balance tx-sender) sale-price) error-insufficient-balance)
        (let
            (
                (commission (compute-commission sale-price))
                (seller-payment (- sale-price commission))
            )
            (try! (stx-transfer? seller-payment tx-sender seller))
            (try! (stx-transfer? commission tx-sender protocol-admin))
            (try! (transfer-token token-id seller tx-sender))
            (map-delete marketplace-listings token-id)
            (ok true)))
)

;; Read-only Functions
(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-registry token-id)
)

(define-read-only (get-asset-listing (token-id uint))
    (map-get? marketplace-listings token-id)
)

;; SIP009: Get the owner of the specified token ID
(define-read-only (get-owner (token-id uint))
    (match (map-get? token-registry token-id)
        token-data (ok (some (get token-owner token-data)))
        (ok none)
    )
)

;; SIP009: Get the last token ID
(define-read-only (get-last-token-id)
    (ok (var-get next-token-id))
)

;; SIP009: Get the token URI
(define-read-only (get-token-uri (token-id uint))
    (match (map-get? token-registry token-id)
        token-data (ok (some (get token-uri token-data)))
        (ok none)
    )
)

;; Admin Functions
(define-public (set-market-commission (new-commission uint))
    (begin
        (asserts! (is-eq tx-sender protocol-admin) error-admin-only)
        (asserts! (<= new-commission u1000) error-invalid-amount) ;; Max 10% fee
        (var-set market-commission new-commission)
        (ok true))
)

(define-public (toggle-market-pause)
    (begin
        (asserts! (is-eq tx-sender protocol-admin) error-admin-only)
        (var-set market-paused (not (var-get market-paused)))
        (ok true))
)

(define-public (update-deadline (token-id uint) (new-expiry-duration uint))
    (let
        ((listing (unwrap! (map-get? marketplace-listings token-id) error-listing-not-found)))
        (asserts! (is-eq tx-sender (get seller listing)) error-not-token-owner)
        (map-set marketplace-listings token-id 
            (merge listing {expiry-block: (+ block-height new-expiry-duration)}))
        (ok true))
)