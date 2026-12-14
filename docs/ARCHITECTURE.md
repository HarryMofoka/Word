# Architecture — Word Platform

## Overview

**Word** is a TypeScript/React + Supabase + Solidity peer-to-peer USDT payment, mutual-trust verification, and dispute-accountability platform.

## Core Modules

1. **Frontend Workspace (`src/`)**
   - `src/app/App.tsx`: Authenticated session & wallet hydration (`primaryWallet.network` aware).
   - `src/app-workspace/WordApp.tsx`: Dashboard, Payment Pay/Request/Mutual Trust flows (`?mutualSession=` and `?pay=` deep-links), Accountability/Disputes, and Wallet Setup recovery.
   - `src/lib/supabase.ts` & `src/services/apiClient.ts`: Shared Supabase client and Edge Function client with idempotency keys (`x-idempotency-key`).
2. **Supabase Edge Functions & Migrations (`supabase/`)**
   - `wallet-challenge/index.ts`: ECDSA `verifyMessage` signer recovery against challenged address.
   - `receipt-verify/index.ts`: Independent RPC receipt verification with sender/ERC-20 `Transfer` log validation and safe deferral (`processing`) when RPC is unavailable.
   - `assistant/index.ts`: Context-aware risk & payment assistant querying live transactions and recent risk assessments.
   - `_shared/cors.ts`: Strict allowlist-based CORS (`ALLOWED_ORIGINS` / `SITE_URL`) with `x-idempotency-key` support.
   - `migrations/20261114000300_harden_usdt_rpcs.sql`: Revokes `anon` execute access on transfer/directory RPCs and enforces `auth.uid()` ownership + balance invariants.
3. **Smart Contracts (`contracts/`)**
   - `WordEscrow.sol`: Agreement-backed escrow with funding, release, timeout refund, `raiseDispute`, and `resolveDispute` arbiter splits.
   - `WordMutualTrustRouter.sol`: Bilateral EIP-712 mutual-approval router.
   - `contracts/test/WordEscrow.t.sol` & `contracts/script/DeployWord.s.sol`: Foundry test & deployment scaffolding.
