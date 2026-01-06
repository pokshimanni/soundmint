;; SoundMint - NFT Music Licensing Platform
;; A decentralized platform for minting music NFTs and managing commercial licenses

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-not-for-sale (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-transfer-failed (err u107))
(define-constant err-already-licensed (err u108))
(define-constant err-invalid-license-type (err u109))
(define-constant err-self-purchase (err u110))
(define-constant err-contract-paused (err u111))
(define-constant err-invalid-metadata (err u112))

;; License type constants
(define-constant license-personal u1)
(define-constant license-commercial u2)
(define-constant license-exclusive u3)

;; Platform fee (2% = 200 basis points)
(define-constant platform-fee-basis-points u200)
(define-constant basis-points-divisor u10000)

;; Data Variables
(define-data-var nft-id-counter uint u0)
(define-data-var contract-paused bool false)
(define-data-var platform-earnings uint u0)

;; Data Maps

;; NFT ownership tracking
(define-map nft-owners uint principal)

;; NFT metadata
(define-map nft-metadata
  uint
  {
    title: (string-ascii 100),
    artist-name: (string-ascii 50),
    genre: (string-ascii 30),
    duration-seconds: uint,
    created-at: uint,
    artist: principal
  }
)

;; Marketplace listings
(define-map marketplace-listings
  uint
  {
    price: uint,
    listed: bool
  }
)

;; License information per NFT
(define-map license-info
  uint
  {
    license-price-personal: uint,
    license-price-commercial: uint,
    license-price-exclusive: uint,
    licenses-sold: uint
  }
)

;; Track who has purchased licenses for which NFT
(define-map user-licenses
  { nft-id: uint, user: principal }
  {
    license-type: uint,
    purchased-at: uint,
    active: bool
  }
)

;; Artist earnings tracking
(define-map artist-earnings principal uint)

;; NFT count per artist
(define-map artist-nft-count principal uint)

;; Private Functions

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-basis-points) basis-points-divisor)
)

;; Calculate artist payment after platform fee
(define-private (calculate-artist-payment (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Update artist earnings
(define-private (add-to-artist-earnings (artist principal) (amount uint))
  (let
    (
      (current-earnings (default-to u0 (map-get? artist-earnings artist)))
    )
    (map-set artist-earnings artist (+ current-earnings amount))
  )
)

;; Increment NFT counter and return new ID
(define-private (get-next-nft-id)
  (let
    (
      (current-id (var-get nft-id-counter))
      (next-id (+ current-id u1))
    )
    (var-set nft-id-counter next-id)
    next-id
  )
)

;; Validate license type
(define-private (is-valid-license-type (license-type uint))
  (or
    (is-eq license-type license-personal)
    (or
      (is-eq license-type license-commercial)
      (is-eq license-type license-exclusive)
    )
  )
)

;; Get license price by type
(define-private (get-license-price (nft-id uint) (license-type uint))
  (let
    (
      (license-data (unwrap! (map-get? license-info nft-id) u0))
    )
    (if (is-eq license-type license-personal)
      (get license-price-personal license-data)
      (if (is-eq license-type license-commercial)
        (get license-price-commercial license-data)
        (if (is-eq license-type license-exclusive)
          (get license-price-exclusive license-data)
          u0
        )
      )
    )
  )
)

;; Public Functions

;; Mint a new music NFT
(define-public (mint-music-nft
  (title (string-ascii 100))
  (artist-name (string-ascii 50))
  (genre (string-ascii 30))
  (duration-seconds uint)
  (price uint)
  (license-price-personal uint)
  (license-price-commercial uint)
  (license-price-exclusive uint)
)
  (let
    (
      (new-nft-id (get-next-nft-id))
      (artist tx-sender)
      (current-count (default-to u0 (map-get? artist-nft-count artist)))
    )
    ;; Validate input
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> (len title) u0) err-invalid-metadata)
    (asserts! (> (len artist-name) u0) err-invalid-metadata)
    (asserts! (> duration-seconds u0) err-invalid-metadata)
    
    ;; Set NFT owner
    (map-set nft-owners new-nft-id artist)
    
    ;; Set NFT metadata
    (map-set nft-metadata new-nft-id
      {
        title: title,
        artist-name: artist-name,
        genre: genre,
        duration-seconds: duration-seconds,
        created-at: stacks-block-height,
        artist: artist
      }
    )
    
    ;; Initialize marketplace listing
    (map-set marketplace-listings new-nft-id
      {
        price: price,
        listed: false
      }
    )
    
    ;; Initialize license info
    (map-set license-info new-nft-id
      {
        license-price-personal: license-price-personal,
        license-price-commercial: license-price-commercial,
        license-price-exclusive: license-price-exclusive,
        licenses-sold: u0
      }
    )
    
    ;; Update artist NFT count
    (map-set artist-nft-count artist (+ current-count u1))
    
    (ok new-nft-id)
  )
)

;; List NFT for sale
(define-public (list-for-sale (nft-id uint) (price uint))
  (let
    (
      (owner (unwrap! (map-get? nft-owners nft-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender owner) err-not-authorized)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set marketplace-listings nft-id
      {
        price: price,
        listed: true
      }
    )
    
    (ok true)
  )
)

;; Delist NFT from sale
(define-public (delist-from-sale (nft-id uint))
  (let
    (
      (owner (unwrap! (map-get? nft-owners nft-id) err-not-found))
      (listing (unwrap! (map-get? marketplace-listings nft-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender owner) err-not-authorized)
    
    (map-set marketplace-listings nft-id
      {
        price: (get price listing),
        listed: false
      }
    )
    
    (ok true)
  )
)

;; Purchase NFT from marketplace
(define-public (purchase-nft (nft-id uint))
  (let
    (
      (owner (unwrap! (map-get? nft-owners nft-id) err-not-found))
      (listing (unwrap! (map-get? marketplace-listings nft-id) err-not-found))
      (metadata (unwrap! (map-get? nft-metadata nft-id) err-not-found))
      (price (get price listing))
      (platform-fee (calculate-platform-fee price))
      (artist-payment (calculate-artist-payment price))
      (original-artist (get artist metadata))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get listed listing) err-not-for-sale)
    (asserts! (not (is-eq tx-sender owner)) err-self-purchase)
    
    ;; Transfer payment to current owner
    (unwrap! (stx-transfer? artist-payment tx-sender owner) err-transfer-failed)
    
    ;; Transfer platform fee
    (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-transfer-failed)
    
    ;; Update platform earnings
    (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
    
    ;; Transfer NFT ownership
    (map-set nft-owners nft-id tx-sender)
    
    ;; Delist NFT
    (map-set marketplace-listings nft-id
      {
        price: price,
        listed: false
      }
    )
    
    (ok true)
  )
)

;; Purchase commercial license for a music NFT
(define-public (purchase-license (nft-id uint) (license-type uint))
  (let
    (
      (metadata (unwrap! (map-get? nft-metadata nft-id) err-not-found))
      (license-data (unwrap! (map-get? license-info nft-id) err-not-found))
      (artist (get artist metadata))
      (license-price (get-license-price nft-id license-type))
      (platform-fee (calculate-platform-fee license-price))
      (artist-payment (calculate-artist-payment license-price))
      (existing-license (map-get? user-licenses { nft-id: nft-id, user: tx-sender }))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-valid-license-type license-type) err-invalid-license-type)
    (asserts! (> license-price u0) err-invalid-price)
    (asserts! (is-none existing-license) err-already-licensed)
    
    ;; Transfer payment to artist
    (unwrap! (stx-transfer? artist-payment tx-sender artist) err-transfer-failed)
    
    ;; Transfer platform fee
    (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-transfer-failed)
    
    ;; Update platform earnings
    (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
    
    ;; Add to artist earnings
    (add-to-artist-earnings artist artist-payment)
    
    ;; Record license purchase
    (map-set user-licenses
      { nft-id: nft-id, user: tx-sender }
      {
        license-type: license-type,
        purchased-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Update licenses sold count
    (map-set license-info nft-id
      (merge license-data { licenses-sold: (+ (get licenses-sold license-data) u1) })
    )
    
    (ok true)
  )
)

;; Transfer NFT to another user
(define-public (transfer-nft (nft-id uint) (recipient principal))
  (let
    (
      (owner (unwrap! (map-get? nft-owners nft-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender owner) err-not-authorized)
    (asserts! (not (is-eq tx-sender recipient)) err-self-purchase)
    
    ;; Transfer ownership
    (map-set nft-owners nft-id recipient)
    
    ;; Auto-delist if listed
    (match (map-get? marketplace-listings nft-id)
      listing (map-set marketplace-listings nft-id
        {
          price: (get price listing),
          listed: false
        }
      )
      true
    )
    
    (ok true)
  )
)

;; Update license pricing
(define-public (set-license-prices
  (nft-id uint)
  (price-personal uint)
  (price-commercial uint)
  (price-exclusive uint)
)
  (let
    (
      (metadata (unwrap! (map-get? nft-metadata nft-id) err-not-found))
      (artist (get artist metadata))
      (license-data (unwrap! (map-get? license-info nft-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender artist) err-not-authorized)
    
    (map-set license-info nft-id
      {
        license-price-personal: price-personal,
        license-price-commercial: price-commercial,
        license-price-exclusive: price-exclusive,
        licenses-sold: (get licenses-sold license-data)
      }
    )
    
    (ok true)
  )
)

;; Withdraw accumulated earnings
(define-public (withdraw-earnings)
  (let
    (
      (earnings (default-to u0 (map-get? artist-earnings tx-sender)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> earnings u0) err-insufficient-payment)
    
    ;; Reset earnings to zero
    (map-set artist-earnings tx-sender u0)
    
    ;; Transfer earnings to artist
    (unwrap! (stx-transfer? earnings (as-contract tx-sender) tx-sender) err-transfer-failed)
    
    (ok earnings)
  )
)

;; Admin: Pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin: Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Admin: Withdraw platform earnings
(define-public (withdraw-platform-earnings)
  (let
    (
      (earnings (var-get platform-earnings))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> earnings u0) err-insufficient-payment)
    
    (var-set platform-earnings u0)
    (ok earnings)
  )
)

;; Read-only Functions

;; Get NFT owner
(define-read-only (get-nft-owner (nft-id uint))
  (ok (map-get? nft-owners nft-id))
)

;; Get NFT metadata
(define-read-only (get-nft-metadata (nft-id uint))
  (ok (map-get? nft-metadata nft-id))
)

;; Get marketplace listing
(define-read-only (get-listing (nft-id uint))
  (ok (map-get? marketplace-listings nft-id))
)

;; Get license information
(define-read-only (get-license-info (nft-id uint))
  (ok (map-get? license-info nft-id))
)

;; Get user license
(define-read-only (get-user-license (nft-id uint) (user principal))
  (ok (map-get? user-licenses { nft-id: nft-id, user: user }))
)

;; Get artist earnings
(define-read-only (get-artist-earnings (artist principal))
  (ok (default-to u0 (map-get? artist-earnings artist)))
)

;; Get artist NFT count
(define-read-only (get-artist-nft-count (artist principal))
  (ok (default-to u0 (map-get? artist-nft-count artist)))
)

;; Get current NFT ID counter
(define-read-only (get-nft-id-counter)
  (ok (var-get nft-id-counter))
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Get platform earnings
(define-read-only (get-platform-earnings)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-get platform-earnings))
  )
)

;; Check if user has license for NFT
(define-read-only (has-license (nft-id uint) (user principal))
  (match (map-get? user-licenses { nft-id: nft-id, user: user })
    license (ok (get active license))
    (ok false)
  )
)

;; title: soundmint-core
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

