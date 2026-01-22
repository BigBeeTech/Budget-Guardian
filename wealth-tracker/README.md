# Expense Ledger

## Overview

Expense Ledger is a decentralized personal finance management smart contract built for the **Budget Guardian** platform. This contract enables users to track expenses, set category-based budgets, and monitor spending patterns entirely on-chain. All financial data remains under user control with transparent, immutable record-keeping.

## Use Case

Managing personal finances requires discipline and visibility. Expense Ledger solves common budgeting challenges:

- **Expense Tracking**: Record every expense with amount, category, description, and timestamp
- **Budget Enforcement**: Set monthly spending limits per category with automatic enforcement
- **Category Organization**: Create custom spending categories (groceries, entertainment, utilities, etc.)
- **Spending Analytics**: View real-time budget status, spending trends, and monthly totals
- **Recurring Expense Support**: Flag recurring expenses for better financial planning
- **Decentralized Privacy**: Your financial data lives on-chain under your control

## Key Features

### Category Management
- Create unlimited custom spending categories
- Toggle categories active/inactive
- Track who created each category
- Organize expenses by purpose

### Budget Control
- Set monthly spending limits per category
- Automatic budget validation on new expenses
- Prevents overspending (transactions fail if budget exceeded)
- Update budgets anytime
- Auto-reset tracking each new month

### Expense Recording
- Log expenses with amount, category, and description
- Mark recurring vs. one-time expenses
- Timestamp every transaction
- Delete expenses if needed
- Immutable audit trail

### Real-Time Analytics
- Check current month spending by category
- View budget status with percentage used
- Calculate remaining budget
- Track total expenses across all time
- Monitor spending patterns

## Technical Details

**Monthly Calculation:**
The contract calculates months based on block height (approximately 4,320 blocks = 30 days). Budgets automatically reset when a new month begins.

**Data Structures:**
- `expenses`: Complete expense records indexed by ID
- `categories`: User-defined spending categories
- `user-budgets`: Monthly limits and tracking per user/category
- `monthly-totals`: Aggregated spending per month/category
- `user-expense-list`: Quick lookup for user ownership

## Usage Examples

### Create a Spending Category
```clarity
(contract-call? .expense-ledger create-category "Groceries")
;; Returns: (ok u1) - Category ID
```

### Set a Monthly Budget
```clarity
(contract-call? .expense-ledger set-budget u1 u500000) ;; $500 limit for category 1
;; Returns: (ok true)
```

### Add an Expense
```clarity
(contract-call? .expense-ledger add-expense u50000 u1 "Weekly shopping at supermarket" false)
;; Returns: (ok u1) - Expense ID
;; Fails with err-budget-exceeded if over limit
```

### Check Budget Status
```clarity
(contract-call? .expense-ledger get-budget-status tx-sender u1)
;; Returns: { monthly-limit: u500000, spent: u50000, remaining: u450000, percentage-used: u10 }
```

### View Monthly Spending
```clarity
(contract-call? .expense-ledger get-monthly-spending tx-sender u1)
;; Returns: (ok u50000) - Total spent this month in category 1
```

### Update Budget Limit
```clarity
(contract-call? .expense-ledger update-budget u1 u600000) ;; Increase to $600
;; Returns: (ok true)
```

### Delete an Expense
```clarity
(contract-call? .expense-ledger delete-expense u1)
;; Returns: (ok true) - Only owner can delete
```

## Error Codes

- `u100` - Unauthorized action
- `u101` - Invalid amount (must be > 0)
- `u102` - Invalid category (inactive or doesn't exist)
- `u103` - Budget exceeded (expense would go over limit)
- `u104` - Not found (expense/budget doesn't exist)
- `u105` - Already exists (duplicate entry)

## Security Features

- **User Isolation**: Users can only modify their own expenses and budgets
- **Budget Enforcement**: Automatic validation prevents overspending
- **Category Protection**: Only category creators can deactivate their categories
- **Ownership Verification**: All mutations check transaction sender
- **Immutable Records**: Blockchain provides permanent audit trail

## Repository Structure

```
wealth-tracker/
├── contracts/
│   └── expense-ledger.clar
├── tests/
│   └── expense-ledger_test.ts
└── README.md
```

## Competition Submission Highlights

This contract demonstrates:

1. **Real-world utility** - Solves actual personal finance challenges
2. **Complex state management** - Multiple interconnected data structures
3. **Automatic enforcement** - Budget limits enforced at contract level
4. **Time-based logic** - Monthly reset and tracking mechanisms
5. **Clean architecture** - Well-organized, maintainable code
6. **Comprehensive features** - Full CRUD operations with analytics
7. **User experience focus** - Helpful read-only functions and clear errors

## Future Enhancements

Potential additions:
- Shared budgets for families/households
- Savings goals tracking
- Income recording
- Financial reports generation
- Category spending insights
- Export functionality
- Multi-currency support