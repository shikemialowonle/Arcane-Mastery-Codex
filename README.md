# Arcane Mastery Codex

A decentralized credential and achievement verification system built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Arcane Mastery Codex enables organizations and individuals (Scribes) to create, issue, and manage verifiable skill credentials (Sigils) to recipients (Adepts). Adepts can organize their earned sigils into themed collections (Tomes) and build a reputation through their accumulated achievements.

## Key Concepts

| Term | Description |
|------|-------------|
| **Codex Keeper** | Contract administrator with special privileges |
| **Scribe** | Registered credential issuer authorized to create and award sigils |
| **Adept** | User who receives and collects sigils |
| **Sigil** | A verifiable skill badge or credential |
| **Tome** | A user-created collection for organizing sigils |
| **Arcanum** | Category classification for sigils |
| **Essence Score** | Reputation points accumulated by earning sigils |

## Core Features

### For Scribes
- **Registration**: Any principal can register as a scribe with an alias
- **Sigil Creation**: Create sigils with a title, lore (description), and arcanum (category)
- **Sigil Inscription**: Award sigils to adepts with a proof-rune (verification URL)
- **Sigil Management**: Seal (deactivate) or empower (reactivate) sigils; nullify (revoke) awarded sigils
- **Sanctioning**: Scribes can be officially verified by the codex keeper

### For Adepts
- **Sigil Collection**: Receive and hold sigils from various scribes
- **Tome Creation**: Create themed collections with custom titles and descriptions
- **Organization**: Enshrine sigils into tomes for display and categorization
- **Reputation Building**: Earn essence points (+10 per sigil) to build reputation

## Contract Functions

### Registration & Setup
```clarity
(initiate-scribe (alias))           ;; Register as a credential issuer
(sanction-scribe (scribe))          ;; Keeper-only: verify a scribe
```

### Sigil Management
```clarity
(forge-sigil (title) (lore) (arcanum))              ;; Create a new sigil type
(inscribe-sigil (recipient) (sigil-id) (proof-rune)) ;; Award sigil to adept
(nullify-sigil (adept) (sigil-id))                  ;; Revoke an awarded sigil
(seal-sigil (sigil-id))                             ;; Deactivate a sigil type
(empower-sigil (sigil-id))                          ;; Reactivate a sigil type
```

### Collection Management
```clarity
(bind-tome (title) (chronicle))                     ;; Create a new collection
(enshrine-sigil-in-tome (tome-id) (sigil-id))       ;; Add sigil to collection
```

### Read-Only Queries
```clarity
(get-sigil (sigil-id))                    ;; Get sigil details
(get-adept-sigil (adept) (sigil-id))      ;; Get adept's specific sigil
(get-scribe-info (scribe))                ;; Get scribe profile
(get-adept-chronicle (adept))             ;; Get adept's stats
(bears-sigil (adept) (sigil-id))          ;; Check if adept holds valid sigil
(get-adept-tome (adept) (tome-id))        ;; Get tome details
(is-sigil-in-tome (tome-id) (sigil-id))   ;; Check tome membership
(get-next-sigil-id)                       ;; Get next available sigil ID
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-keeper-only` | Action restricted to codex keeper |
| u101 | `err-not-found` | Requested resource does not exist |
| u102 | `err-already-exists` | Resource already exists |
| u103 | `err-unauthorized` | Caller lacks permission |
| u104 | `err-invalid-input` | Input validation failed |
| u105 | `err-already-claimed` | Sigil already awarded to adept |
| u106 | `err-not-scribe` | Caller is not the sigil's scribe |
| u107 | `err-sigil-sealed` | Sigil is deactivated or already nullified |
| u108 | `err-invalid-principal` | Invalid principal address |

## Data Constraints

- **Titles/Aliases**: 1-50 ASCII characters
- **Lore (descriptions)**: 1-200 ASCII characters
- **Chronicles**: 1-150 ASCII characters
- **Arcanum (categories)**: 1-30 ASCII characters
- **Proof-runes (URLs)**: 0-100 ASCII characters

## Usage Example

```clarity
;; 1. Register as a scribe
(contract-call? .arcane-codex initiate-scribe "Blockchain Academy")

;; 2. Create a sigil
(contract-call? .arcane-codex forge-sigil 
    "Clarity Apprentice" 
    "Demonstrated foundational knowledge in Clarity smart contract development"
    "Development")

;; 3. Award to an adept
(contract-call? .arcane-codex inscribe-sigil 
    'ST1ADEPT... 
    u1 
    "https://verify.academy/cert/12345")

;; 4. Adept creates a tome and adds their sigil
(contract-call? .arcane-codex bind-tome 
    "My Dev Journey" 
    "Collection of my blockchain development credentials")
(contract-call? .arcane-codex enshrine-sigil-in-tome u1 u1)
```

## Security Considerations

- Only registered scribes can create and award sigils
- Scribes can only manage sigils they created
- Adepts cannot award sigils to themselves
- Nullified sigils remain on-chain but are marked invalid
- The codex keeper role should be transferred to a multisig or DAO for production use
