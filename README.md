# UtilChain - Utility Token with Usage Tracking

A comprehensive utility token smart contract built for the Stacks blockchain ecosystem that enables service creation, usage tracking, and seamless token-based payments.

## Overview

UtilChain provides a complete infrastructure for utility tokens with advanced usage tracking capabilities. Service providers can create services with custom pricing, while users can seamlessly pay for and access these services using UTIL tokens. The contract maintains detailed analytics and usage statistics for all interactions.

## Features

### Core Token Functionality
- **SIP-010 Compliant**: Full compliance with Stacks Improvement Proposal 010 fungible token standard
- **Mint/Burn Operations**: Administrative controls for token supply management
- **Secure Transfers**: Built-in authorization checks and balance validation

### Service Management
- **Service Creation**: Anyone can create services with custom names and pricing
- **Dynamic Pricing**: Service creators can update costs in real-time
- **Service Status Control**: Activate/deactivate services as needed
- **Creator Permissions**: Service creators maintain control over their services

### Advanced Usage Tracking
- **Individual User Analytics**: Track usage patterns per user per service
- **Global Service Statistics**: Monitor total revenue and unique user counts
- **Service History**: Maintain comprehensive logs of user interactions
- **Real-time Metrics**: Access current usage data and trends

### Authorization System
- **Time-based Access Control**: Grant temporary access to specific services
- **Granular Permissions**: Control access at the service-user level
- **Automatic Expiry**: Authorization expires based on block height
- **Revocation Support**: Instantly revoke access when needed

## Contract Architecture

### Data Structures

#### Services
```clarity
{
  service-id: uint,
  name: string-ascii 64,
  cost-per-use: uint,
  is-active: bool,
  total-uses: uint,
  created-by: principal
}
```

#### User Usage Tracking
```clarity
{
  user: principal,
  service-id: uint,
  total-uses: uint,
  total-spent: uint,
  last-used: uint
}
```

#### Global Usage Statistics
```clarity
{
  service-id: uint,
  total-revenue: uint,
  unique-users: uint
}
```

## Getting Started

### Prerequisites
- Stacks blockchain development environment
- Clarinet CLI tool for testing and deployment
- Stacks wallet for interaction

### Installation

1. Clone the repository:
```bash
git clone https://github.com/chineyee/utilchain
cd utilchain
```

2. Install dependencies:
```bash
clarinet requirements
```

3. Run tests:
```bash
clarinet test
```

### Deployment

1. Configure your deployment settings in `Clarinet.toml`
2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### Creating a Service
```clarity
;; Create a new service with cost of 1000 UTIL tokens per use
(contract-call? .utilchain create-service "AI Text Analysis" u1000000)
```

### Using a Service
```clarity
;; Use service with ID 1
(contract-call? .utilchain use-service u1)
```

### Checking Usage Statistics
```clarity
;; Get user's usage for service ID 1
(contract-call? .utilchain get-user-usage 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Get global statistics for service ID 1
(contract-call? .utilchain get-global-usage-stats u1)
```

### Service Authorization
```clarity
;; Authorize a user for 144 blocks (~24 hours)
(contract-call? .utilchain authorize-service-access u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u144)
```

## API Reference

### Public Functions

#### Token Operations
- `transfer(amount, from, to, memo)` - Transfer tokens between accounts
- `mint(amount, recipient)` - Mint new tokens (owner only)
- `burn(amount)` - Burn tokens from caller's account

#### Service Management
- `create-service(name, cost-per-use)` - Create a new service
- `update-service-status(service-id, is-active)` - Enable/disable service
- `update-service-cost(service-id, new-cost)` - Update service pricing

#### Service Usage
- `use-service(service-id)` - Pay for and use a service
- `authorize-service-access(service-id, user, duration)` - Grant access
- `revoke-service-access(service-id, user)` - Revoke access

### Read-Only Functions

#### Token Information
- `get-name()` - Get token name
- `get-symbol()` - Get token symbol  
- `get-decimals()` - Get decimal places
- `get-balance(who)` - Get account balance
- `get-total-supply()` - Get total token supply

#### Service Information
- `get-service(service-id)` - Get service details
- `get-service-count()` - Get total number of services
- `is-user-authorized(service-id, user)` - Check authorization status

#### Usage Analytics
- `get-user-usage(user, service-id)` - Get user's usage statistics
- `get-global-usage-stats(service-id)` - Get global service statistics
- `get-user-service-history(user)` - Get user's service history

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | err-owner-only | Operation restricted to contract owner |
| 101 | err-not-token-owner | Unauthorized token transfer |
| 102 | err-insufficient-balance | Insufficient token balance |
| 103 | err-invalid-amount | Invalid amount specified |
| 104 | err-service-not-found | Service does not exist |
| 105 | err-service-inactive | Service is currently inactive |
| 106 | err-unauthorized | Unauthorized operation |

## Security Considerations

- **Access Control**: Service creators maintain control over their services
- **Balance Validation**: All transfers validate sufficient balance
- **Authorization Expiry**: Time-based access control prevents indefinite access
- **Input Validation**: All public functions validate input parameters

## Testing

The contract includes comprehensive tests covering:
- Token functionality and SIP-010 compliance
- Service creation and management
- Usage tracking accuracy
- Authorization system functionality
- Error handling and edge cases

Run the test suite:
```bash
clarinet test
```