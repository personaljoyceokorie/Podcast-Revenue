;; Decentralized Podcast Platform - A blockchain-based podcast monetization system Contract
;; Enables creators to monetize content through tiered subscriptions and programmatic advertising
;; Features include multi-tier subscription management, targeted ad campaigns, automated revenue distribution, and creator earnings tracking

;; Error codes for transaction failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PODCAST-NOT-FOUND (err u101))
(define-constant ERR-SUBSCRIPTION-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-ALREADY-SUBSCRIBED (err u104))
(define-constant ERR-INSUFFICIENT-BALANCE (err u105))
(define-constant ERR-INVALID-DURATION (err u106))
(define-constant ERR-SUBSCRIPTION-EXPIRED (err u107))
(define-constant ERR-AD-CAMPAIGN-NOT-FOUND (err u108))
(define-constant ERR-INVALID-PERCENTAGE (err u109))
(define-constant ERR-CAMPAIGN-ENDED (err u110))
(define-constant ERR-INVALID-TIER (err u111))
(define-constant ERR-INVALID-INPUT (err u112))
(define-constant ERR-EMPTY-STRING (err u113))

;; Contract deployer address for administrative functions
(define-constant contract-owner tx-sender)

;; Platform revenue percentage taken from all transactions
(define-constant platform-fee-percentage u5)

;; String length constraints for data validation
(define-constant max-podcast-title-length u100)
(define-constant max-podcast-description-length u500)
(define-constant max-tier-name-length u50)
(define-constant max-tier-benefits-length u200)

;; Financial constraints in microSTX
(define-constant minimum-subscription-price u1000)
(define-constant maximum-subscription-price u1000000000)
(define-constant maximum-campaign-budget u1000000000000)

;; Time-based constraints in blockchain blocks
(define-constant minimum-subscription-duration u144)
(define-constant maximum-subscription-duration u525600)

;; Ad campaign constraints
(define-constant maximum-impressions-per-transaction u1000000)

;; Core podcast data storage mapping podcast IDs to their metadata and statistics
(define-map podcast-registry
  { podcast-identifier: uint }
  {
    content-creator: principal,
    podcast-title: (string-ascii 100),
    podcast-description: (string-ascii 500),
    base-subscription-cost: uint,
    active-subscriber-count: uint,
    cumulative-revenue: uint,
    creation-block-height: uint,
    active-status: bool
  }
)

;; Subscription tier definitions allowing flexible pricing models per podcast
(define-map membership-tiers
  { podcast-identifier: uint, tier-identifier: uint }
  {
    tier-name: (string-ascii 50),
    tier-price: uint,
    access-duration-blocks: uint,
    tier-benefits-description: (string-ascii 200)
  }
)

;; Active user subscriptions tracking access rights and expiration
(define-map user-podcast-subscriptions
  { subscriber-address: principal, podcast-identifier: uint }
  {
    active-tier-id: uint,
    subscription-start-block: uint,
    subscription-end-block: uint,
    total-amount-paid: uint,
    automatic-renewal-enabled: bool
  }
)

;; Advertising campaign configurations and budget tracking
(define-map advertising-campaigns
  { campaign-identifier: uint }
  {
    advertiser-address: principal,
    campaign-title: (string-ascii 100),
    targeted-podcast-id: (optional uint),
    total-campaign-budget: uint,
    budget-spent-amount: uint,
    cost-per-thousand-impressions: uint,
    campaign-start-block: uint,
    campaign-end-block: uint,
    campaign-active-status: bool
  }
)

;; Ad performance metrics tracking impressions and revenue per campaign per podcast
(define-map advertisement-performance-metrics
  { campaign-identifier: uint, podcast-identifier: uint, recording-block: uint }
  {
    total-impressions-count: uint,
    generated-revenue-amount: uint
  }
)

;; Creator financial records tracking all revenue streams and withdrawals
(define-map content-creator-financials
  { creator-address: principal }
  {
    subscription-revenue-total: uint,
    advertising-revenue-total: uint,
    available-withdrawal-balance: uint,
    last-withdrawal-block-height: uint
  }
)

;; Auto-incrementing counters for unique identifier generation
(define-data-var podcast-id-counter uint u1)
(define-data-var campaign-id-counter uint u1)

;; Retrieves the current blockchain height for time-based validations
(define-read-only (get-current-block-height)
  block-height
)

;; Verifies if a user's subscription is currently valid based on block height
(define-read-only (verify-active-subscription (subscriber-address principal) (podcast-identifier uint))
  (match (map-get? user-podcast-subscriptions { subscriber-address: subscriber-address, podcast-identifier: podcast-identifier })
    subscription-record (>= (get subscription-end-block subscription-record) block-height)
    false
  )
)

;; Computes the platform fee amount from a given transaction value
(define-private (compute-platform-fee (transaction-amount uint))
  (/ (* transaction-amount platform-fee-percentage) u100)
)

;; Validates string inputs are non-empty and within specified length limits
(define-private (validate-string-length (input-string (string-ascii 500)) (maximum-allowed-length uint))
  (and 
    (> (len input-string) u0)
    (<= (len input-string) maximum-allowed-length)
  )
)

;; Ensures pricing falls within acceptable minimum and maximum bounds
(define-private (validate-price-range (price-amount uint))
  (and 
    (>= price-amount minimum-subscription-price)
    (<= price-amount maximum-subscription-price)
  )
)

;; Verifies duration values meet minimum and maximum block requirements
(define-private (validate-duration-bounds (duration-in-blocks uint))
  (and 
    (>= duration-in-blocks minimum-subscription-duration)
    (<= duration-in-blocks maximum-subscription-duration)
  )
)

;; Confirms a podcast exists in the registry and is currently active
(define-private (confirm-podcast-active (podcast-identifier uint))
  (match (map-get? podcast-registry { podcast-identifier: podcast-identifier })
    podcast-data (get active-status podcast-data)
    false
  )
)

;; Validates optional podcast targeting for ad campaigns
(define-private (validate-campaign-target (optional-podcast-id (optional uint)))
  (match optional-podcast-id
    specific-podcast-id (and 
                          (> specific-podcast-id u0)
                          (confirm-podcast-active specific-podcast-id))
    true
  )
)

;; Registers a new podcast with title, description, and base subscription price
(define-public (register-new-podcast 
  (podcast-title (string-ascii 100)) 
  (podcast-description (string-ascii 500)) 
  (base-subscription-price uint))
  (let 
    (
      (new-podcast-id (var-get podcast-id-counter))
      (sanitized-title podcast-title)
      (sanitized-description podcast-description)
    )
    (asserts! (validate-string-length sanitized-title max-podcast-title-length) ERR-INVALID-INPUT)
    (asserts! (validate-string-length sanitized-description max-podcast-description-length) ERR-INVALID-INPUT)
    (asserts! (validate-price-range base-subscription-price) ERR-INVALID-AMOUNT)
    
    (map-set podcast-registry
      { podcast-identifier: new-podcast-id }
      {
        content-creator: tx-sender,
        podcast-title: sanitized-title,
        podcast-description: sanitized-description,
        base-subscription-cost: base-subscription-price,
        active-subscriber-count: u0,
        cumulative-revenue: u0,
        creation-block-height: block-height,
        active-status: true
      }
    )
    
    (map-set membership-tiers
      { podcast-identifier: new-podcast-id, tier-identifier: u1 }
      {
        tier-name: "Basic",
        tier-price: base-subscription-price,
        access-duration-blocks: u1440,
        tier-benefits-description: "Access to all episodes"
      }
    )
    
    (var-set podcast-id-counter (+ new-podcast-id u1))
    (ok new-podcast-id)
  )
)

;; Creates a new subscription tier with custom pricing and benefits
(define-public (create-membership-tier 
  (podcast-identifier uint) 
  (tier-identifier uint) 
  (tier-name (string-ascii 50)) 
  (tier-price uint) 
  (duration-in-blocks uint) 
  (benefits-description (string-ascii 200)))
  (let
    (
      (podcast-data (unwrap! (map-get? podcast-registry { podcast-identifier: podcast-identifier }) ERR-PODCAST-NOT-FOUND))
      (validated-podcast-id podcast-identifier)
      (validated-tier-id tier-identifier)
      (sanitized-tier-name tier-name)
      (sanitized-benefits benefits-description)
    )
    (asserts! (is-eq (get content-creator podcast-data) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> validated-podcast-id u0) ERR-INVALID-INPUT)
    (asserts! (> validated-tier-id u0) ERR-INVALID-INPUT)
    (asserts! (validate-string-length sanitized-tier-name max-tier-name-length) ERR-INVALID-INPUT)
    (asserts! (validate-price-range tier-price) ERR-INVALID-AMOUNT)
    (asserts! (validate-duration-bounds duration-in-blocks) ERR-INVALID-DURATION)
    (asserts! (validate-string-length sanitized-benefits max-tier-benefits-length) ERR-INVALID-INPUT)
    
    (map-set membership-tiers
      { podcast-identifier: validated-podcast-id, tier-identifier: validated-tier-id }
      {
        tier-name: sanitized-tier-name,
        tier-price: tier-price,
        access-duration-blocks: duration-in-blocks,
        tier-benefits-description: sanitized-benefits
      }
    )
    (ok true)
  )
)

;; Processes a new subscription purchase for a specific podcast tier
(define-public (purchase-podcast-subscription (podcast-identifier uint) (tier-identifier uint))
  (let
    (
      (validated-podcast-id podcast-identifier)
      (validated-tier-id tier-identifier)
      (podcast-data (unwrap! (map-get? podcast-registry { podcast-identifier: validated-podcast-id }) ERR-PODCAST-NOT-FOUND))
      (tier-data (unwrap! (map-get? membership-tiers { podcast-identifier: validated-podcast-id, tier-identifier: validated-tier-id }) ERR-INVALID-TIER))
      (subscription-cost (get tier-price tier-data))
      (subscription-duration (get access-duration-blocks tier-data))
      (calculated-platform-fee (compute-platform-fee subscription-cost))
      (creator-net-revenue (- subscription-cost calculated-platform-fee))
      (existing-subscription (map-get? user-podcast-subscriptions { subscriber-address: tx-sender, podcast-identifier: validated-podcast-id }))
    )
    (asserts! (> validated-podcast-id u0) ERR-INVALID-INPUT)
    (asserts! (> validated-tier-id u0) ERR-INVALID-INPUT)
    (asserts! (get active-status podcast-data) ERR-PODCAST-NOT-FOUND)
    (asserts! (is-none existing-subscription) ERR-ALREADY-SUBSCRIBED)
    (asserts! (> subscription-cost u0) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? subscription-cost tx-sender (get content-creator podcast-data)))
    
    (map-set user-podcast-subscriptions
      { subscriber-address: tx-sender, podcast-identifier: validated-podcast-id }
      {
        active-tier-id: validated-tier-id,
        subscription-start-block: block-height,
        subscription-end-block: (+ block-height subscription-duration),
        total-amount-paid: subscription-cost,
        automatic-renewal-enabled: false
      }
    )
    
    (map-set podcast-registry
      { podcast-identifier: validated-podcast-id }
      (merge podcast-data {
        active-subscriber-count: (+ (get active-subscriber-count podcast-data) u1),
        cumulative-revenue: (+ (get cumulative-revenue podcast-data) subscription-cost)
      })
    )
    
    (match (map-get? content-creator-financials { creator-address: (get content-creator podcast-data) })
      existing-financials (map-set content-creator-financials
        { creator-address: (get content-creator podcast-data) }
        (merge existing-financials {
          subscription-revenue-total: (+ (get subscription-revenue-total existing-financials) creator-net-revenue),
          available-withdrawal-balance: (+ (get available-withdrawal-balance existing-financials) creator-net-revenue)
        })
      )
      (map-set content-creator-financials
        { creator-address: (get content-creator podcast-data) }
        {
          subscription-revenue-total: creator-net-revenue,
          advertising-revenue-total: u0,
          available-withdrawal-balance: creator-net-revenue,
          last-withdrawal-block-height: u0
        }
      )
    )
    
    (ok true)
  )
)

;; Extends an existing subscription for the same tier duration
(define-public (extend-podcast-subscription (podcast-identifier uint))
  (let
    (
      (validated-podcast-id podcast-identifier)
      (subscription-data (unwrap! (map-get? user-podcast-subscriptions { subscriber-address: tx-sender, podcast-identifier: validated-podcast-id }) ERR-SUBSCRIPTION-NOT-FOUND))
      (tier-data (unwrap! (map-get? membership-tiers { podcast-identifier: validated-podcast-id, tier-identifier: (get active-tier-id subscription-data) }) ERR-INVALID-TIER))
      (podcast-data (unwrap! (map-get? podcast-registry { podcast-identifier: validated-podcast-id }) ERR-PODCAST-NOT-FOUND))
      (renewal-cost (get tier-price tier-data))
      (renewal-duration (get access-duration-blocks tier-data))
      (calculated-platform-fee (compute-platform-fee renewal-cost))
      (creator-net-revenue (- renewal-cost calculated-platform-fee))
    )
    (asserts! (> validated-podcast-id u0) ERR-INVALID-INPUT)
    
    (try! (stx-transfer? renewal-cost tx-sender (get content-creator podcast-data)))
    
    (map-set user-podcast-subscriptions
      { subscriber-address: tx-sender, podcast-identifier: validated-podcast-id }
      (merge subscription-data {
        subscription-end-block: (+ (get subscription-end-block subscription-data) renewal-duration),
        total-amount-paid: (+ (get total-amount-paid subscription-data) renewal-cost)
      })
    )
    
    (match (map-get? content-creator-financials { creator-address: (get content-creator podcast-data) })
      existing-financials (map-set content-creator-financials
        { creator-address: (get content-creator podcast-data) }
        (merge existing-financials {
          subscription-revenue-total: (+ (get subscription-revenue-total existing-financials) creator-net-revenue),
          available-withdrawal-balance: (+ (get available-withdrawal-balance existing-financials) creator-net-revenue)
        })
      )
      false
    )
    
    (ok true)
  )
)

;; Launches a new advertising campaign with budget and targeting parameters
(define-public (launch-advertising-campaign 
  (campaign-title (string-ascii 100)) 
  (targeted-podcast-id (optional uint)) 
  (campaign-budget uint) 
  (cost-per-mille uint) 
  (campaign-duration-blocks uint))
  (let
    (
      (new-campaign-id (var-get campaign-id-counter))
      (sanitized-title campaign-title)
    )
    (asserts! (validate-string-length sanitized-title max-podcast-title-length) ERR-INVALID-INPUT)
    (asserts! (and (>= campaign-budget minimum-subscription-price) (<= campaign-budget maximum-campaign-budget)) ERR-INVALID-AMOUNT)
    (asserts! (> cost-per-mille u0) ERR-INVALID-AMOUNT)
    (asserts! (validate-duration-bounds campaign-duration-blocks) ERR-INVALID-DURATION)
    (asserts! (validate-campaign-target targeted-podcast-id) ERR-PODCAST-NOT-FOUND)
    
    (map-set advertising-campaigns
      { campaign-identifier: new-campaign-id }
      {
        advertiser-address: tx-sender,
        campaign-title: sanitized-title,
        targeted-podcast-id: targeted-podcast-id,
        total-campaign-budget: campaign-budget,
        budget-spent-amount: u0,
        cost-per-thousand-impressions: cost-per-mille,
        campaign-start-block: block-height,
        campaign-end-block: (+ block-height campaign-duration-blocks),
        campaign-active-status: true
      }
    )
    
    (try! (stx-transfer? campaign-budget tx-sender (as-contract tx-sender)))
    
    (var-set campaign-id-counter (+ new-campaign-id u1))
    (ok new-campaign-id)
  )
)

;; Records ad impressions and distributes revenue to podcast creators
(define-public (log-advertisement-impressions 
  (campaign-identifier uint) 
  (podcast-identifier uint) 
  (impression-count uint))
  (let
    (
      (validated-campaign-id campaign-identifier)
      (validated-podcast-id podcast-identifier)
      (validated-impressions impression-count)
      (campaign-data (unwrap! (map-get? advertising-campaigns { campaign-identifier: validated-campaign-id }) ERR-AD-CAMPAIGN-NOT-FOUND))
      (podcast-data (unwrap! (map-get? podcast-registry { podcast-identifier: validated-podcast-id }) ERR-PODCAST-NOT-FOUND))
      (revenue-per-single-impression (/ (get cost-per-thousand-impressions campaign-data) u1000))
      (calculated-total-revenue (* validated-impressions revenue-per-single-impression))
      (calculated-platform-fee (compute-platform-fee calculated-total-revenue))
      (creator-net-revenue (- calculated-total-revenue calculated-platform-fee))
      (updated-spent-amount (+ (get budget-spent-amount campaign-data) calculated-total-revenue))
    )
    (asserts! (> validated-campaign-id u0) ERR-INVALID-INPUT)
    (asserts! (> validated-podcast-id u0) ERR-INVALID-INPUT)
    (asserts! (and (> validated-impressions u0) (<= validated-impressions maximum-impressions-per-transaction)) ERR-INVALID-AMOUNT)
    (asserts! (is-eq tx-sender (get content-creator podcast-data)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get campaign-active-status campaign-data) ERR-CAMPAIGN-ENDED)
    (asserts! (>= (get campaign-end-block campaign-data) block-height) ERR-CAMPAIGN-ENDED)
    (asserts! (<= updated-spent-amount (get total-campaign-budget campaign-data)) ERR-INSUFFICIENT-BALANCE)
    
    (match (get targeted-podcast-id campaign-data)
      specific-target-id (asserts! (is-eq specific-target-id validated-podcast-id) ERR-UNAUTHORIZED-ACCESS)
      true
    )
    
    (map-set advertising-campaigns
      { campaign-identifier: validated-campaign-id }
      (merge campaign-data { budget-spent-amount: updated-spent-amount })
    )
    
    (match (map-get? advertisement-performance-metrics { campaign-identifier: validated-campaign-id, podcast-identifier: validated-podcast-id, recording-block: block-height })
      existing-metrics (map-set advertisement-performance-metrics
        { campaign-identifier: validated-campaign-id, podcast-identifier: validated-podcast-id, recording-block: block-height }
        {
          total-impressions-count: (+ (get total-impressions-count existing-metrics) validated-impressions),
          generated-revenue-amount: (+ (get generated-revenue-amount existing-metrics) calculated-total-revenue)
        }
      )
      (map-set advertisement-performance-metrics
        { campaign-identifier: validated-campaign-id, podcast-identifier: validated-podcast-id, recording-block: block-height }
        {
          total-impressions-count: validated-impressions,
          generated-revenue-amount: calculated-total-revenue
        }
      )
    )
    
    (try! (as-contract (stx-transfer? creator-net-revenue tx-sender (get content-creator podcast-data))))
    
    (match (map-get? content-creator-financials { creator-address: (get content-creator podcast-data) })
      existing-financials (map-set content-creator-financials
        { creator-address: (get content-creator podcast-data) }
        (merge existing-financials {
          advertising-revenue-total: (+ (get advertising-revenue-total existing-financials) creator-net-revenue),
          available-withdrawal-balance: (+ (get available-withdrawal-balance existing-financials) creator-net-revenue)
        })
      )
      (map-set content-creator-financials
        { creator-address: (get content-creator podcast-data) }
        {
          subscription-revenue-total: u0,
          advertising-revenue-total: creator-net-revenue,
          available-withdrawal-balance: creator-net-revenue,
          last-withdrawal-block-height: u0
        }
      )
    )
    
    (ok calculated-total-revenue)
  )
)

;; Allows creators to withdraw their accumulated earnings
(define-public (withdraw-creator-earnings)
  (let
    (
      (financial-data (unwrap! (map-get? content-creator-financials { creator-address: tx-sender }) ERR-UNAUTHORIZED-ACCESS))
      (withdrawal-amount (get available-withdrawal-balance financial-data))
    )
    (asserts! (> withdrawal-amount u0) ERR-INVALID-AMOUNT)
    
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    
    (map-set content-creator-financials
      { creator-address: tx-sender }
      (merge financial-data {
        available-withdrawal-balance: u0,
        last-withdrawal-block-height: block-height
      })
    )
    
    (ok withdrawal-amount)
  )
)

;; Retrieves complete podcast information by ID
(define-read-only (get-podcast-details (podcast-identifier uint))
  (map-get? podcast-registry { podcast-identifier: podcast-identifier })
)

;; Retrieves subscription information for a specific user and podcast
(define-read-only (get-user-subscription (subscriber-address principal) (podcast-identifier uint))
  (map-get? user-podcast-subscriptions { subscriber-address: subscriber-address, podcast-identifier: podcast-identifier })
)

;; Retrieves tier configuration details
(define-read-only (get-tier-configuration (podcast-identifier uint) (tier-identifier uint))
  (map-get? membership-tiers { podcast-identifier: podcast-identifier, tier-identifier: tier-identifier })
)

;; Retrieves advertising campaign details
(define-read-only (get-campaign-details (campaign-identifier uint))
  (map-get? advertising-campaigns { campaign-identifier: campaign-identifier })
)

;; Retrieves creator financial summary
(define-read-only (get-creator-financial-summary (creator-address principal))
  (map-get? content-creator-financials { creator-address: creator-address })
)

;; Retrieves ad performance metrics for specific campaign and podcast
(define-read-only (get-impression-metrics 
  (campaign-identifier uint) 
  (podcast-identifier uint) 
  (recording-block uint))
  (map-get? advertisement-performance-metrics { campaign-identifier: campaign-identifier, podcast-identifier: podcast-identifier, recording-block: recording-block })
)

;; Checks if a user has active access to a podcast with expiration details
(define-read-only (verify-subscription-status (subscriber-address principal) (podcast-identifier uint))
  (match (map-get? user-podcast-subscriptions { subscriber-address: subscriber-address, podcast-identifier: podcast-identifier })
    subscription-record
      {
        has-access: (>= (get subscription-end-block subscription-record) block-height),
        tier-id: (get active-tier-id subscription-record),
        expires-at: (get subscription-end-block subscription-record)
      }
    {
      has-access: false,
      tier-id: u0,
      expires-at: u0
    }
  )
)