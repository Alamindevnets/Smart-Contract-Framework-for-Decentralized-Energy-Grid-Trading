import { describe, it, expect, beforeEach } from "vitest";
import { uintCV, principalCV, boolCV } from "@stacks/transactions";

const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const wallet1 = accounts.get("wallet_1")!;
const wallet2 = accounts.get("wallet_2")!;

describe("p2p-auction-market contract", () => {
  beforeEach(() => {
    simnet.setEpoch("2.1");
  });

  describe("Sell Orders", () => {
    it("should allow user to create sell order", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "create-sell-order",
        [uintCV(100), uintCV(50), uintCV(1000)],
        wallet1
      );
      expect(result.result).toBeOk(uintCV(1));
    });

    it("should reject sell order with zero amount", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "create-sell-order",
        [uintCV(0), uintCV(50), uintCV(1000)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(3));
    });

    it("should reject sell order with zero price", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "create-sell-order",
        [uintCV(100), uintCV(0), uintCV(1000)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(4));
    });

    it("should reject sell order with invalid expiration", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "create-sell-order",
        [uintCV(100), uintCV(50), uintCV(1)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(4));
    });
  });

  describe("Buy Orders", () => {
    it("should allow user to create buy order", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "create-buy-order",
        [uintCV(100), uintCV(50), uintCV(1000)],
        wallet1
      );
      expect(result.result).toBeOk(uintCV(1));
    });

    it("should reject buy order with zero amount", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "create-buy-order",
        [uintCV(0), uintCV(50), uintCV(1000)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(3));
    });

    it("should reject buy order with zero price", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "create-buy-order",
        [uintCV(100), uintCV(0), uintCV(1000)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(4));
    });
  });

  describe("Order Cancellation", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "p2p-auction-market",
        "create-sell-order",
        [uintCV(100), uintCV(50), uintCV(1000)],
        wallet1
      );
    });

    it("should allow order creator to cancel order", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "cancel-order",
        [uintCV(1)],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject cancellation by non-creator", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "cancel-order",
        [uintCV(1)],
        wallet2
      );
      expect(result.result).toBeErr(uintCV(1));
    });
  });

  describe("Order Queries", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "p2p-auction-market",
        "create-sell-order",
        [uintCV(100), uintCV(50), uintCV(1000)],
        wallet1
      );
    });

    it("should return order details", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "get-order",
        [uintCV(1)],
        deployer
      );
      expect(result.result.type).toBe("ok");
    });

    it("should return total orders", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "get-total-orders",
        [],
        deployer
      );
      expect(result.result).toBeOk(uintCV(1));
    });
  });

  describe("Market Fee Management", () => {
    it("should allow owner to set market fee", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "set-market-fee",
        [uintCV(150)],
        deployer
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject fee setting by non-owner", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "set-market-fee",
        [uintCV(150)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(1));
    });

    it("should reject fee exceeding maximum", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "set-market-fee",
        [uintCV(2000)],
        deployer
      );
      expect(result.result).toBeErr(uintCV(4));
    });

    it("should allow owner to set fee recipient", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "set-fee-recipient",
        [principalCV(wallet1)],
        deployer
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject fee recipient setting by non-owner", () => {
      const result = simnet.callPublicFn(
        "p2p-auction-market",
        "set-fee-recipient",
        [principalCV(wallet1)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(1));
    });
  });
});
