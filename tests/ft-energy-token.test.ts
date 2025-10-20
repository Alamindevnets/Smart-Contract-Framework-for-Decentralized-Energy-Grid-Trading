import { describe, it, expect, beforeEach } from "vitest";
import { uintCV, principalCV, boolCV } from "@stacks/transactions";

const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const wallet1 = accounts.get("wallet_1")!;
const wallet2 = accounts.get("wallet_2")!;

describe("ft-energy-token contract", () => {
  beforeEach(() => {
    simnet.setEpoch("2.1");
  });

  describe("Minting", () => {
    it("should allow owner to mint tokens", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "mint",
        [uintCV(1000), principalCV(wallet1)],
        deployer
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject minting by non-owner", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "mint",
        [uintCV(1000), principalCV(wallet1)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(1));
    });

    it("should reject minting zero amount", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "mint",
        [uintCV(0), principalCV(wallet1)],
        deployer
      );
      expect(result.result).toBeErr(uintCV(4));
    });
  });

  describe("Transfers", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "ft-energy-token",
        "mint",
        [uintCV(1000), principalCV(wallet1)],
        deployer
      );
    });

    it("should allow transfer between accounts", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "transfer",
        [uintCV(500), principalCV(wallet1), principalCV(wallet2)],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject transfer with insufficient balance", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "transfer",
        [uintCV(2000), principalCV(wallet1), principalCV(wallet2)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(5));
    });

    it("should reject transfer to self", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "transfer",
        [uintCV(500), principalCV(wallet1), principalCV(wallet1)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(5));
    });

    it("should reject transfer of zero amount", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "transfer",
        [uintCV(0), principalCV(wallet1), principalCV(wallet2)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(4));
    });
  });

  describe("Approvals", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "ft-energy-token",
        "mint",
        [uintCV(1000), principalCV(wallet1)],
        deployer
      );
    });

    it("should allow owner to approve spender", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "approve",
        [principalCV(wallet2), uintCV(500)],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject approval to self", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "approve",
        [principalCV(wallet1), uintCV(500)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(1));
    });
  });

  describe("Burning", () => {
    beforeEach(() => {
      simnet.callPublicFn(
        "ft-energy-token",
        "mint",
        [uintCV(1000), principalCV(wallet1)],
        deployer
      );
    });

    it("should allow owner to burn their tokens", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "burn",
        [uintCV(500)],
        wallet1
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject burning zero amount", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "burn",
        [uintCV(0)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(4));
    });
  });

  describe("Ownership", () => {
    it("should allow owner to transfer ownership", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "transfer-ownership",
        [principalCV(wallet1)],
        deployer
      );
      expect(result.result).toBeOk(boolCV(true));
    });

    it("should reject ownership transfer by non-owner", () => {
      const result = simnet.callPublicFn(
        "ft-energy-token",
        "transfer-ownership",
        [principalCV(wallet2)],
        wallet1
      );
      expect(result.result).toBeErr(uintCV(1));
    });
  });
});
