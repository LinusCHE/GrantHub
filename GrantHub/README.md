# GrantHub 🎯

**Empowering Communities Through Quadratic Funding on Bitcoin**

GrantHub is a next-generation quadratic funding platform built on the Stacks blockchain, enabling communities to democratically allocate resources for public goods. By combining Bitcoin's security with mathematical funding optimality, GrantHub ensures that community consensus matters more than capital concentration.

## 🌟 What is Quadratic Funding?

Quadratic funding is a democratic capital allocation mechanism that mathematically optimizes resource distribution:

- **Community > Capital**: Many small contributions outweigh few large ones
- **Democratic Principles**: Number of supporters matters more than contribution size
- **Mathematically Optimal**: Proven to reflect true community preferences
- **Sybil Resistant**: One contribution per address prevents manipulation

## ✨ Core Features

- **Funding Cycles**: Create time-bound funding periods with flexible parameters
- **Pool Contributions**: Anyone can contribute to amplify community support
- **Project Registration**: Open system for projects seeking funding
- **Support with STX**: Back projects using Stacks tokens
- **Quadratic Distribution**: Automatic allocation rewarding broad support
- **Bitcoin Security**: Inherit Bitcoin's security through Stacks PoX
- **Full Transparency**: Every transaction is publicly verifiable on-chain

## 🏗️ Platform Architecture

### Smart Contract Design

**Funding Cycles**
- Time-based periods defined by block heights
- Pool balance funded by sponsors and contributors
- Support multiple projects per cycle
- Coordinator-managed lifecycle

**Projects**
- Community-submitted initiatives seeking support
- Track total received and unique contributor count
- Managed by project recipients
- Receive direct contributions + pool distribution

**Contribution Records**
- One contribution per address per project
- Complete transparency of all supporters
- Funds secured in contract until cycle closure
- Block height tracking for auditability

**Distribution Algorithm**
- Formula: `√(contributor_count) × base_amount`
- Fair allocation from pool balance
- Prevents plutocratic outcomes

## 📖 Usage Examples

### Initializing a Funding Cycle

```clarity
(contract-call? .granthub initialize-funding-cycle 
  "Builder Grants 2025" 
  "Supporting innovative projects on Stacks"
  u10080)  ;; ~70 days in blocks
```

### Contributing to Pool

```clarity
(contract-call? .granthub contribute-to-pool 
  u1          ;; cycle-id
  u50000000)  ;; 50 STX in microSTX
```

### Adding a Project

```clarity
(contract-call? .granthub add-project
  u1  ;; cycle-id
  "Cross-Chain Bridge Protocol"
  "Building secure bridges between Stacks and other chains")
```

### Supporting a Project

```clarity
(contract-call? .granthub support-project
  u1        ;; cycle-id
  u1        ;; project-id
  u5000000) ;; 5 STX
```

### Claiming Payout (Recipients)

```clarity
(contract-call? .granthub claim-payout
  u1  ;; cycle-id
  u1) ;; project-id
```

## 🔒 Security Model

- **One contribution per address**: Prevents Sybil attacks via multiple small contributions
- **Time-locked cycles**: Strict start and end block enforcement
- **Recipient-only claims**: Only project creators can claim payouts
- **Closure required**: Cycles must be closed before distributions
- **Contract custody**: All STX held securely until legitimate claim

## 🛣️ Development Roadmap

### ✅ Phase 1: Foundation (Current)
- Core quadratic funding implementation
- Single contribution per supporter per project
- Basic cycle management

### 🔄 Phase 2: Enhanced Algorithm
- Full quadratic calculation: sum of √(individual contributions)
- Proportional distribution across projects
- Advanced metrics and analytics

### 🔜 Phase 3: Identity Integration
- BrightID integration
- Gitcoin Passport support
- Worldcoin verification
- Enhanced Sybil resistance

### 📅 Phase 4: Feature Expansion
- Multi-token support (SIP-010)
- Milestone-based distributions
- NFT rewards for supporters
- Recurring funding cycles

### 🌐 Phase 5: Ecosystem Growth
- DAO governance features
- Web application interface
- Mobile applications
- Comprehensive analytics
- Third-party API
