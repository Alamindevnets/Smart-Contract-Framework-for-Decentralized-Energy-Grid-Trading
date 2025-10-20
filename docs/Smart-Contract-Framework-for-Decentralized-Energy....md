# **STACKS ENERGY GRID TRADING**

Product Requirement Document (PRD)

## **1\. Executive Summary**

The Stacks Energy Grid Trading platform is a decentralized peer-to-peer (P2P) marketplace built on the Stacks blockchain, secured by Bitcoin. Its primary goal is to enable "prosumers" (consumers who also produce renewable energy, e.g., via solar panels) to securely and transparently trade their surplus energy (measured in kilowatt-hours, kWh) directly with local consumers. The system eliminates centralized intermediaries, reduces transaction costs, and leverages the Clarity smart contract language for deterministic, auditable energy settlements. The core mechanism involves a tokenized representation of energy (e.g., NRG Tokens) and an automated order book for matching buyers and sellers.

## **2\. Objectives and Goals**

* **Decentralization:** Eliminate the need for a central utility company to manage P2P energy trades.  
* **Transparency:** Record all energy generation, consumption, and trading transactions immutably on the Stacks blockchain.  
* **Efficiency:** Automate the trade matching and settlement process using Clarity smart contracts, reducing latency and operational overhead.  
* **Tokenization:** Create a SIP-010 Fungible Token (FT) to represent energy capacity/value traded on the platform.  
* **Integration:** Utilize Gaia for secure, private storage of high-frequency smart meter readings and user metadata.

## **3\. System Overview**

The system operates as a **Decentralized Auction Market**. Prosumers register their Distributed Energy Resources (DERs) and smart meters on-chain. Energy is traded based on real-time or time-slotted availability. The Stacks blockchain serves as the settlement layer, while the front-end application facilitates the order placement, monitoring, and visualization of grid activity. Transaction finality is ensured by Bitcoin via the Proof-of-Transfer (PoX) consensus.

**Core Flow:**

1. **Measurement:** Smart Meter (off-chain hardware) measures excess kWh and submits a cryptographic proof or signed hash of the reading to the smart contract.  
2. **Token Issuance/Offer:** Prosumer creates a sell order for Energy Tokens.  
3. **Market Matching:** The Order Book contract matches buyer and seller orders based on price and quantity.  
4. **Settlement:** The Trade contract atomically executes the token transfer (Energy Token for STX or stablecoin) and updates the on-chain ledger.

## **4\. Core Modules**

1. **Identity Module:** User registration and authorization management.  
2. **Asset Tokenization Module:** Creation and management of the Fungible Energy Token (SIP-010).  
3. **Order Management Module:** Functions for creating, canceling, and fulfilling buy/sell orders.  
4. **Settlement Module:** Atomic exchange of Energy Tokens for currency (STX or sBTC).  
5. **Data Registry Module:** On-chain registry for meter hashes and off-chain Gaia URIs.

## **5\. Smart Contract Design (Modular Architecture)**

Contracts are listed in order of importance and deployment sequence.

### **Contract 1: ft-energy-token (Asset Tokenization)**

* **Purpose:** To define, mint, transfer, and burn the fungible token (e.g., $NRG) used to represent the tradable unit of energy capacity/value. This token is the primary medium of exchange within the grid marketplace.  
* **Data Structure:** Implements the SIP-010 Fungible Token Trait.

(define-fungible-token energy-token uint)  
;; Defines the token instance and its data type (uint for amount)

* **Justification:** Implementing a dedicated SIP-010 contract ensures maximum interoperability with Stacks wallets, decentralized exchanges, and analytic tools. It decouples the core asset from the complex market logic, enhancing security and modularity.

### **Contract 2: prosumer-registry (Identity and Meter Data)**

* **Purpose:** To register and authorize prosumer addresses and link them to their unique smart meter identifiers (Meter IDs). It also stores the Gaia URI where the high-frequency meter data and signed energy consumption/generation reports are privately stored.  
* **Data Structure:**

(define-map prosumer-info principal {  
    meter-id: (string-ascii 64),  
    gaia-uri: (string-ascii 256),    
    is-active: bool  
})

(define-map meter-to-owner (string-ascii 64\) principal)

* **Justification:** This contract establishes the necessary identity layer, ensuring that only registered and verified entities can interact with the trading contracts. Using Gaia URIs minimizes on-chain storage costs for bulk meter readings and maintains user data privacy, only anchoring the necessary hash on-chain (SIP-019 style anchoring).

### **Contract 3: p2p-auction-market (Order Book & Matching)**

* **Purpose:** Manages the decentralized, non-custodial order book. Prosumers submit sell orders and consumers submit buy orders, which are matched by price and quantity. This contract handles the trade negotiation and triggers the final settlement.  
* **Data Structure:**

(define-map orders uint {  
    owner: principal,  
    token-amount: uint,  
    price-per-token: uint,  ; Price denominated in STX/sBTC  
    is-buy-order: bool,  
    timestamp: uint  
})

(define-data-var last-order-id uint u0)

* **Justification:** Separating the market logic from the asset token (Contract 1\) allows for easy upgrades and changes to the auction mechanism (e.g., switching from a simple limit order book to a Vickrey auction) without needing to redeploy the fungible token asset. It acts as the central engine for economic activity.

## **6\. Technical Stack**

* **Blockchain Layer:** Stacks 2.5 (secured by Bitcoin)  
* **Smart Contract Language:** Clarity v2.1  
* **Storage Layer:** Gaia decentralized storage for off-chain metadata (JSON reports containing meter readings and time-series data)  
* **API Integration:** Stacks.js / Hiro API endpoints for user and contract interactions  
* **Standards & SIPs:**  
  * **SIP-010:** Standard for the Fungible Energy Token (ft-energy-token).  
  * **SIP-018:** Signed Structured Data for proving the authenticity of off-chain meter data submitted to the contract.  
  * **SIP-019:** Transaction Anchoring/Metadata linking on-chain data to off-chain Gaia reports.  
  * **SIP-028/029 (sBTC):** Potential future use of sBTC as the primary settlement currency, leveraging the decentralized Bitcoin peg.

## **7\. User Roles & Permissions**

* **Prosumer (Producer/Consumer):**  
  * **Permissions:** Register meter, create sell orders, submit signed Gaia URIs, receive payment for sold energy.  
  * **Interaction:** Interacts with prosumer-registry, ft-energy-token, and p2p-auction-market.  
* **Consumer (Buyer):**  
  * **Permissions:** Create buy orders, send payment (STX/sBTC) to the market contract, receive Energy Tokens.  
  * **Interaction:** Interacts with ft-energy-token and p2p-auction-market.  
* **Regulator/Auditor (Read-Only):**  
  * **Permissions:** View transaction history, check registered prosumer and meter IDs, verify on-chain hashes against Gaia records.  
  * **Interaction:** Primarily reads data from the Stacks blockchain and Gaia.  
* **Administrator (Deployer/Limited Governance):**  
  * **Permissions:** Set initial contract parameters (fees, currency address), upgrade contract components (via trait implementations). This role should be minimal and eventually transitioned to DAO governance.

## **8\. Workflow Summary**

1. **Registration:** Prosumer calls prosumer-registry::register-meter with their Meter ID and initial Gaia URI.  
2. **Order Placement (Sell):** Prosumer calls p2p-auction-market::create-sell-order specifying the amount of $NRG (energy-token) and the minimum STX price per token.  
3. **Order Placement (Buy):** Consumer calls p2p-auction-market::create-buy-order specifying the desired $NRG amount and maximum STX price.  
4. **Matching:** The p2p-auction-market contract's public match-orders function is called (potentially by an off-chain relay service or a transaction sponsor), identifying the best available counter-order.  
5. Execution (Atomic Swap): The match-orders function executes an atomic swap:  
   a. Transfers STX from the Buyer to the Seller.  
   b. Transfers $NRG (via ft-energy-token::transfer) from the Seller to the Buyer.  
   c. Updates the on-chain order records.  
6. **Off-Chain Fulfillment:** The utility grid or smart meter infrastructure (upon receiving the on-chain confirmation) redirects the physical energy flow from the Seller to the Buyer.  
7. **Data Update:** Prosumer regularly publishes new signed meter data to Gaia and anchors a new hash via the prosumer-registry contract, ensuring data provenance.

## **9\. Security & Compliance Considerations**

* **Clarity Safety:** Use Clarity's predictable execution model to prevent reentrancy and unexpected contract states. Use asserts\! for precondition checks (e.g., minimum price, ownership).  
* **Custodian Risk:** The exchange should be non-custodial, ensuring tokens/STX are only held briefly during the atomic swap execution and never permanently held by the market contract.  
* **Proof of Energy:** The system relies on cryptographically signed data (SIP-018) from the Smart Meter to ensure that the $NRG tokens being sold are backed by actual, verifiable energy generation.  
* **Decentralization of Data:** Utilizing Gaia ensures meter readings remain private and owned by the Prosumer, only exposed to authorized auditors or regulatory bodies via the anchored URI.  
* **Audit Trails:** All financial settlements and asset movements are public and auditable on the Stacks layer, secured by Bitcoin finality.

## **10\. Future Enhancements**

* **DAO Governance:** Implementation of SIP-013 (Fungible Token Standards for Governance) to allow $NRG holders or a separate governance token to vote on market fees, contract upgrade paths, and core parameters.  
* **Optimized Auction:** Explore implementing a continuous double auction mechanism on Stacks or utilizing a fast Stacks Subnet for higher-frequency order matching.  
* **sBTC Integration:** Migrate the settlement currency from STX to sBTC to facilitate easier on- and off-ramps to the Bitcoin ecosystem.  
* **AI/ML Integration:** Allow authorized nodes (integrated off-chain) to use historical Gaia data to predict local supply/demand, optimizing market efficiency.

\--- END OF DOCUMENT \---