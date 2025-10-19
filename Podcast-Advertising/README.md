# Decentralized Podcast Platform

A blockchain-based podcast monetization system built on the Stacks blockchain that enables content creators to monetize their podcasts through tiered subscriptions and programmatic advertising.

## Overview

This smart contract provides a comprehensive solution for podcast creators to manage subscriptions, create multiple pricing tiers, run advertising campaigns, and receive automated revenue distribution. All transactions are transparent, immutable, and executed on-chain.

## Features

### For Content Creators

- **Podcast Registration**: Register podcasts with title, description, and base subscription price
- **Flexible Pricing Tiers**: Create multiple subscription tiers with custom pricing and durations
- **Subscription Management**: Automatic tracking of active subscribers and revenue
- **Advertising Revenue**: Earn from targeted advertising campaigns on your content
- **Revenue Tracking**: Comprehensive financial dashboard tracking subscription and ad revenue
- **Instant Withdrawals**: Withdraw accumulated earnings at any time

### For Subscribers

- **Tiered Access**: Choose from multiple subscription tiers based on budget and needs
- **Flexible Duration**: Subscriptions with customizable duration periods
- **Easy Renewal**: Extend subscriptions seamlessly
- **Transparent Pricing**: All costs are clearly defined on-chain

### For Advertisers

- **Targeted Campaigns**: Create campaigns targeting specific podcasts or broad network
- **Budget Control**: Set campaign budgets with CPM (cost per thousand impressions) pricing
- **Performance Tracking**: Detailed metrics on impressions and spend
- **Time-Based Campaigns**: Define campaign duration in blockchain blocks

## Technical Specifications

### Constants and Limits

**Financial Constraints:**
- Platform Fee: 5% of all transactions
- Minimum Subscription Price: 1,000 microSTX
- Maximum Subscription Price: 1,000,000,000 microSTX
- Maximum Campaign Budget: 1,000,000,000,000 microSTX

**Time Constraints:**
- Minimum Subscription Duration: 144 blocks (approximately 1 day)
- Maximum Subscription Duration: 525,600 blocks (approximately 1 year)

**String Length Limits:**
- Podcast Title: 100 characters
- Podcast Description: 500 characters
- Tier Name: 50 characters
- Tier Benefits: 200 characters

**Campaign Constraints:**
- Maximum Impressions Per Transaction: 1,000,000

### Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks permission for this operation
- `ERR-PODCAST-NOT-FOUND (u101)`: Podcast does not exist
- `ERR-SUBSCRIPTION-NOT-FOUND (u102)`: User has no subscription
- `ERR-INVALID-AMOUNT (u103)`: Payment amount is invalid
- `ERR-ALREADY-SUBSCRIBED (u104)`: User already has active subscription
- `ERR-INSUFFICIENT-BALANCE (u105)`: Insufficient funds for operation
- `ERR-INVALID-DURATION (u106)`: Duration outside valid range
- `ERR-SUBSCRIPTION-EXPIRED (u107)`: Subscription has expired
- `ERR-AD-CAMPAIGN-NOT-FOUND (u108)`: Campaign does not exist
- `ERR-INVALID-PERCENTAGE (u109)`: Percentage value is invalid
- `ERR-CAMPAIGN-ENDED (u110)`: Campaign is no longer active
- `ERR-INVALID-TIER (u111)`: Subscription tier not found
- `ERR-INVALID-INPUT (u112)`: Input validation failed
- `ERR-EMPTY-STRING (u113)`: Required string is empty

## Public Functions

### Content Creator Functions

#### register-new-podcast
```clarity
(register-new-podcast 
  (podcast-title (string-ascii 100))
  (podcast-description (string-ascii 500))
  (base-subscription-price uint))
```
Registers a new podcast with initial configuration. Returns the new podcast ID.

**Parameters:**
- `podcast-title`: Title of the podcast (1-100 characters)
- `podcast-description`: Description of the podcast (1-500 characters)
- `base-subscription-price`: Base subscription price in microSTX

**Returns:** `(ok uint)` with the new podcast ID

#### create-membership-tier
```clarity
(create-membership-tier
  (podcast-identifier uint)
  (tier-identifier uint)
  (tier-name (string-ascii 50))
  (tier-price uint)
  (duration-in-blocks uint)
  (benefits-description (string-ascii 200)))
```
Creates a new subscription tier for an existing podcast.

**Parameters:**
- `podcast-identifier`: ID of the podcast
- `tier-identifier`: Unique tier ID
- `tier-name`: Name of the tier (1-50 characters)
- `tier-price`: Price in microSTX
- `duration-in-blocks`: Access duration in blockchain blocks
- `benefits-description`: Description of tier benefits (1-200 characters)

**Returns:** `(ok true)` on success

#### withdraw-creator-earnings
```clarity
(withdraw-creator-earnings)
```
Withdraws all accumulated earnings to the creator's address.

**Returns:** `(ok uint)` with the withdrawal amount

#### log-advertisement-impressions
```clarity
(log-advertisement-impressions
  (campaign-identifier uint)
  (podcast-identifier uint)
  (impression-count uint))
```
Records ad impressions and processes revenue distribution. Only callable by podcast creator.

**Parameters:**
- `campaign-identifier`: ID of the advertising campaign
- `podcast-identifier`: ID of the podcast
- `impression-count`: Number of impressions to record

**Returns:** `(ok uint)` with the total revenue generated

### Subscriber Functions

#### purchase-podcast-subscription
```clarity
(purchase-podcast-subscription
  (podcast-identifier uint)
  (tier-identifier uint))
```
Purchases a new subscription to a podcast at the specified tier.

**Parameters:**
- `podcast-identifier`: ID of the podcast
- `tier-identifier`: ID of the desired tier

**Returns:** `(ok true)` on success

#### extend-podcast-subscription
```clarity
(extend-podcast-subscription
  (podcast-identifier uint))
```
Extends an existing subscription for the same duration as the current tier.

**Parameters:**
- `podcast-identifier`: ID of the podcast

**Returns:** `(ok true)` on success

### Advertiser Functions

#### launch-advertising-campaign
```clarity
(launch-advertising-campaign
  (campaign-title (string-ascii 100))
  (targeted-podcast-id (optional uint))
  (campaign-budget uint)
  (cost-per-mille uint)
  (campaign-duration-blocks uint))
```
Launches a new advertising campaign with specified parameters.

**Parameters:**
- `campaign-title`: Title of the campaign (1-100 characters)
- `targeted-podcast-id`: Optional specific podcast to target
- `campaign-budget`: Total budget in microSTX
- `cost-per-mille`: Cost per 1000 impressions (CPM)
- `campaign-duration-blocks`: Campaign duration in blocks

**Returns:** `(ok uint)` with the new campaign ID

## Read-Only Functions

### get-podcast-details
Returns complete podcast information including creator, title, description, pricing, subscriber count, and revenue.

### get-user-subscription
Returns subscription details for a specific user and podcast.

### get-tier-configuration
Returns configuration details for a specific subscription tier.

### get-campaign-details
Returns advertising campaign information including budget, spend, and targeting.

### get-creator-financial-summary
Returns financial summary for a creator including subscription revenue, ad revenue, and available balance.

### get-impression-metrics
Returns ad performance metrics for a specific campaign, podcast, and recording block.

### verify-subscription-status
Checks if a user has active access to a podcast and returns expiration details.

### verify-active-subscription
Boolean check if a subscription is currently valid.

### get-current-block-height
Returns the current blockchain height.

## Revenue Distribution

All revenue (subscriptions and advertising) is automatically split:
- **95%** goes to the content creator
- **5%** goes to the platform

Revenue is tracked separately for subscriptions and advertising, and can be withdrawn by creators at any time.

## Data Storage

The contract uses the following data structures:

- **podcast-registry**: Core podcast metadata and statistics
- **membership-tiers**: Subscription tier configurations
- **user-podcast-subscriptions**: Active user subscriptions
- **advertising-campaigns**: Campaign configurations and budgets
- **advertisement-performance-metrics**: Ad performance tracking
- **content-creator-financials**: Creator revenue and withdrawals

## Security Features

- Input validation on all string inputs and numeric values
- Authorization checks ensuring only podcast creators can modify their content
- Balance verification before processing payments
- Campaign budget enforcement
- Subscription expiration validation
- Protection against duplicate subscriptions

## Usage Examples

### Registering a Podcast
```clarity
(contract-call? .podcast-platform register-new-podcast
  "My Awesome Podcast"
  "A podcast about blockchain technology and decentralization"
  u50000)
```

### Creating a Premium Tier
```clarity
(contract-call? .podcast-platform create-membership-tier
  u1
  u2
  "Premium"
  u100000
  u4320
  "Ad-free experience with exclusive content")
```

### Subscribing to a Podcast
```clarity
(contract-call? .podcast-platform purchase-podcast-subscription
  u1
  u1)
```

### Launching an Ad Campaign
```clarity
(contract-call? .podcast-platform launch-advertising-campaign
  "Summer Sale Campaign"
  (some u1)
  u1000000
  u50
  u1440)
```